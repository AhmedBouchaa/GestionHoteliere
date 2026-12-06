-- =====================================================================
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 10 : package PKG_RESERVATION (cas obligatoire : Reservations)
-- Prerequis : scripts 06 (v2), 07, 08 et 09 executes.
-- A executer avec la connexion HOTEL (F5). Rejouable (CREATE OR REPLACE).
-- ---------------------------------------------------------------------
-- Choix de conception :
--  * Droits (cf. matrice de l'enonce) :
--      ADMINISTRATEUR      : consulter
--      RECEPTIONNISTE      : creer, modifier, consulter
--      CHEF RECEPTIONNISTE : creer, modifier, annuler, consulter
--  * Une reservation est creee CONFIRMEE : l'acompte (> 0) est obligatoire.
--  * Annulation manuelle possible avant le jour d'arrivee ; l'acompte est
--    rembourse si l'annulation a lieu au moins 2 jours avant l'arrivee,
--    sinon il est conserve par l'hotel.
--  * L'historique et le statut des chambres sont geres par les triggers
--    du script 08 : le package ne les ecrit pas.
--  * "Annulation automatique" : toute reservation restee CONFIRMEE alors
--    que sa date d'arrivee est strictement passee est consideree comme
--    un no-show et annulee (l'acompte est conserve).
--  * Suppression logique : le chef marque la reservation ACTIF = 'N' ; elle
--    disparait des recherches et de la disponibilite sans effacer la ligne.
--    Une reservation CONFIRMEE dont le sejour a commence est refusee.
-- =====================================================================
SET DEFINE OFF;

CREATE OR REPLACE PACKAGE PKG_RESERVATION AS
  PROCEDURE ajouter(p_login        IN  VARCHAR2,
                    p_idclt        IN  NUMBER,
                    p_chambre      IN  VARCHAR2,
                    p_nb_personnes IN  NUMBER,
                    p_arrivee      IN  DATE,
                    p_depart       IN  DATE,
                    p_acompte      IN  NUMBER,
                    p_num_reserv   OUT NUMBER);

  PROCEDURE modifier(p_login        IN VARCHAR2,
                     p_num          IN NUMBER,
                     p_arrivee      IN DATE   DEFAULT NULL,
                     p_depart       IN DATE   DEFAULT NULL,
                     p_nb_personnes IN NUMBER DEFAULT NULL);

  PROCEDURE annuler(p_login IN VARCHAR2, p_num IN NUMBER);

  -- Suppression logique (chef) : la ligne reste en base avec ACTIF = 'N'.
  PROCEDURE supprimer_logique(p_login IN VARCHAR2, p_num IN NUMBER);

  FUNCTION acompte_remboursable(p_num IN NUMBER) RETURN NUMBER;

  PROCEDURE annuler_non_payees;
  PROCEDURE envoyer_rappels;

  -- p_login ajoute pour controler l'acces en lecture (chef, receptionniste ou admin)
  FUNCTION rechercher(p_login   IN VARCHAR2,
                      p_num     IN NUMBER   DEFAULT NULL,
                      p_idclt   IN NUMBER   DEFAULT NULL,
                      p_chambre IN VARCHAR2 DEFAULT NULL,
                      p_debut   IN DATE     DEFAULT NULL,
                      p_fin     IN DATE     DEFAULT NULL,
                      p_statut  IN VARCHAR2 DEFAULT NULL,
                      p_mode    IN VARCHAR2 DEFAULT 'ET') RETURN SYS_REFCURSOR;
END PKG_RESERVATION;
/

CREATE OR REPLACE PACKAGE BODY PKG_RESERVATION AS

  c_delai_annulation CONSTANT NUMBER := 2;
  c_delai_rappel     CONSTANT NUMBER := 2;

  FUNCTION lire(p_num IN NUMBER) RETURN RESERVATION%ROWTYPE IS
    v_r RESERVATION%ROWTYPE;
  BEGIN
    SELECT * INTO v_r FROM RESERVATION WHERE NumReserv = p_num;
    RETURN v_r;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_RESERVATION_INEXISTANTE, TO_CHAR(p_num));
      RETURN v_r;
  END lire;

  -- Verifie que le login correspond a un employe ACTIF ayant le droit voulu.
  --  * p_chef_seulement    = TRUE : CHEF RECEPTIONNISTE uniquement
  --  * p_lecture_seulement = TRUE : CHEF, RECEPTIONNISTE ou ADMIN
  --  * sinon (ecriture)          : RECEPTIONNISTE ou CHEF
  PROCEDURE verifier_acces(p_login             IN VARCHAR2,
                           p_chef_seulement    IN BOOLEAN DEFAULT FALSE,
                           p_lecture_seulement IN BOOLEAN DEFAULT FALSE) IS
    v_role UTILISATEUR.ROLE%TYPE;
  BEGIN
    BEGIN
      SELECT u.ROLE INTO v_role
        FROM UTILISATEUR u JOIN EMPLOYE e ON e.IdEmploye = u.IdEmploye
       WHERE u.Login = LOWER(TRIM(p_login))
         AND e.STATUT = 'ACTIF';
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_UTILISATEUR_INCONNU, p_login);
    END;

    IF p_chef_seulement THEN
      IF v_role <> 'CHEF RECEPTIONNISTE' THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_CHEF_SEULEMENT);
      END IF;
    ELSIF p_lecture_seulement THEN
      IF v_role NOT IN ('CHEF RECEPTIONNISTE', 'RECEPTIONNISTE', 'ADMINISTRATEUR') THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_ROLE_NON_AUTORISE);
      END IF;
    ELSE
      IF v_role NOT IN ('RECEPTIONNISTE', 'CHEF RECEPTIONNISTE') THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_ROLE_NON_AUTORISE);
      END IF;
    END IF;
  END verifier_acces;

  PROCEDURE notifier(p_idclt IN NUMBER, p_num IN NUMBER, p_type IN VARCHAR2, p_texte IN VARCHAR2) IS
    v_email CLIENT.EmailClt%TYPE;
    v_tel   CLIENT.TelClt%TYPE;
    v_canal VARCHAR2(10);
  BEGIN
    SELECT EmailClt, TelClt INTO v_email, v_tel FROM CLIENT WHERE IdClt = p_idclt;
    v_canal := CASE WHEN v_email IS NOT NULL THEN 'EMAIL'
                    WHEN v_tel   IS NOT NULL THEN 'SMS'
                    ELSE 'EMAIL' END;
    INSERT INTO NOTIFICATION_CLIENT (IdNotif, IdClt, NumReserv, TypeNotif, CANAL, DESTINATAIRE, MESSAGE, DATE_ENVOI)
    VALUES (SEQ_NOTIFICATION.NEXTVAL, p_idclt, p_num, p_type, v_canal,
            NVL(v_email, v_tel), p_texte, SYSDATE);
    PKG_MESSAGES.info('Notification ' || p_type || ' (' || v_canal || ') : ' || p_texte);
  END notifier;

  FUNCTION chambre_libre(p_chambre IN VARCHAR2, p_debut IN DATE, p_fin IN DATE,
                         p_exclu IN NUMBER DEFAULT NULL) RETURN BOOLEAN IS
    v_statut CHAMBRE.STATUT%TYPE;
    v_nb     NUMBER;
  BEGIN
    BEGIN
      SELECT STATUT INTO v_statut
        FROM CHAMBRE WHERE NumChambre = TRIM(p_chambre) AND ACTIF = 'O';
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_INEXISTANTE, p_chambre);
    END;

    IF v_statut = 'MAINTENANCE' AND p_debut <= TRUNC(SYSDATE) THEN
      RETURN FALSE;
    END IF;

    SELECT COUNT(*) INTO v_nb
      FROM RESERVATION
     WHERE NumChambre = TRIM(p_chambre)
       AND STATUT = 'CONFIRMEE'
       AND ACTIF = 'O'
       AND NumReserv <> NVL(p_exclu, -1)
       AND DATE_ARRIVEE < p_fin
       AND DATE_DEPART  > p_debut;
    RETURN v_nb = 0;
  END chambre_libre;

  PROCEDURE ajouter(p_login        IN  VARCHAR2,
                    p_idclt        IN  NUMBER,
                    p_chambre      IN  VARCHAR2,
                    p_nb_personnes IN  NUMBER,
                    p_arrivee      IN  DATE,
                    p_depart       IN  DATE,
                    p_acompte      IN  NUMBER,
                    p_num_reserv   OUT NUMBER) IS
    v_arr   DATE := TRUNC(p_arrivee);
    v_dep   DATE := TRUNC(p_depart);
    v_nom   VARCHAR2(200);
    v_cap   CHAMBRE.CAPACITE%TYPE;
    v_prix  CHAMBRE.PRIX_NUIT%TYPE;
    v_total NUMBER;
    v_num   NUMBER;
  BEGIN
    verifier_acces(p_login);

    IF v_arr IS NULL OR v_dep IS NULL OR v_dep <= v_arr THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_AUCUNE_NUITEE);
    END IF;
    IF v_arr < TRUNC(SYSDATE) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ARRIVEE_PASSEE, TO_CHAR(v_arr, 'DD/MM/YYYY'));
    END IF;

    BEGIN
      SELECT TRIM(PrenomClt || ' ' || NomClt) INTO v_nom FROM CLIENT WHERE IdClt = p_idclt;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_INEXISTANT, TO_CHAR(p_idclt));
    END;

    BEGIN
      SELECT CAPACITE, PRIX_NUIT INTO v_cap, v_prix
        FROM CHAMBRE WHERE NumChambre = TRIM(p_chambre) AND ACTIF = 'O';
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_INEXISTANTE, p_chambre);
    END;
    IF p_nb_personnes IS NULL OR p_nb_personnes < 1 OR p_nb_personnes > v_cap THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_PERSONNES_CAPACITE,
                         TO_CHAR(p_nb_personnes) || ' pers. / capacite ' || v_cap);
    END IF;

    IF NOT chambre_libre(p_chambre, v_arr, v_dep) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_INDISPONIBLE, p_chambre);
    END IF;

    v_total := (v_dep - v_arr) * v_prix;
    IF p_acompte IS NULL OR p_acompte <= 0 OR p_acompte > v_total THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ACOMPTE_INVALIDE,
                         'total ' || TO_CHAR(v_total, 'FM999990.00'));
    END IF;

    SELECT SEQ_RESERVATION.NEXTVAL INTO v_num FROM DUAL;
    INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART,
                             DATE_RESERVATION, STATUT, MONTANT_TOTAL, MONTANT_RESERV)
    VALUES (v_num, p_idclt, TRIM(p_chambre), p_nb_personnes, v_arr, v_dep,
            SYSDATE, 'CONFIRMEE', v_total, p_acompte);

    notifier(p_idclt, v_num, 'CONFIRMATION',
             PKG_MESSAGES.texte_confirmation(v_nom, v_num, TRIM(p_chambre), v_arr, v_dep, p_acompte));

    p_num_reserv := v_num;
    COMMIT;
  END ajouter;

  PROCEDURE modifier(p_login        IN VARCHAR2,
                     p_num          IN NUMBER,
                     p_arrivee      IN DATE   DEFAULT NULL,
                     p_depart       IN DATE   DEFAULT NULL,
                     p_nb_personnes IN NUMBER DEFAULT NULL) IS
    v_r        RESERVATION%ROWTYPE;
    v_arr      DATE;
    v_dep      DATE;
    v_nb       NUMBER;
    v_cap      CHAMBRE.CAPACITE%TYPE;
    v_prix     CHAMBRE.PRIX_NUIT%TYPE;
    v_total    NUMBER;
    v_dates_ch BOOLEAN;
  BEGIN
    verifier_acces(p_login);
    v_r := lire(p_num);
    IF v_r.ACTIF = 'N' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_RESERVATION_SUPPRIMEE, TO_CHAR(p_num));
    END IF;
    IF v_r.STATUT <> 'CONFIRMEE' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_RESERV_NON_MODIFIABLE, v_r.STATUT);
    END IF;
    v_arr := NVL(TRUNC(p_arrivee), v_r.DATE_ARRIVEE);
    v_dep := NVL(TRUNC(p_depart),  v_r.DATE_DEPART);
    v_nb  := NVL(p_nb_personnes,   v_r.NbrPersonne);
    v_dates_ch := (v_arr <> v_r.DATE_ARRIVEE OR v_dep <> v_r.DATE_DEPART);
    IF v_dep <= v_arr THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_AUCUNE_NUITEE);
    END IF;
    IF v_arr <> v_r.DATE_ARRIVEE AND v_arr < TRUNC(SYSDATE) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ARRIVEE_PASSEE, TO_CHAR(v_arr, 'DD/MM/YYYY'));
    END IF;
    SELECT CAPACITE, PRIX_NUIT INTO v_cap, v_prix FROM CHAMBRE WHERE NumChambre = v_r.NumChambre;
    IF v_nb < 1 OR v_nb > v_cap THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_PERSONNES_CAPACITE,
                         TO_CHAR(v_nb) || ' pers. / capacite ' || v_cap);
    END IF;
    IF v_dates_ch THEN
      IF NOT chambre_libre(v_r.NumChambre, v_arr, v_dep, p_num) THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_INDISPONIBLE, v_r.NumChambre);
      END IF;
      v_total := (v_dep - v_arr) * v_prix;
    ELSE
      v_total := v_r.MONTANT_TOTAL;
    END IF;
    UPDATE RESERVATION
       SET DATE_ARRIVEE  = v_arr,
           DATE_DEPART   = v_dep,
           NbrPersonne   = v_nb,
           MONTANT_TOTAL = v_total
     WHERE NumReserv = p_num;
    COMMIT;
  END modifier;

  FUNCTION acompte_remboursable(p_num IN NUMBER) RETURN NUMBER IS
    v_r RESERVATION%ROWTYPE;
  BEGIN
    v_r := lire(p_num);
    IF v_r.DATE_ARRIVEE - TRUNC(SYSDATE) >= c_delai_annulation THEN
      RETURN 1;
    END IF;
    RETURN 0;
  END acompte_remboursable;

  PROCEDURE annuler(p_login IN VARCHAR2, p_num IN NUMBER) IS
    v_r    RESERVATION%ROWTYPE;
    v_nom  VARCHAR2(200);
    v_remb NUMBER;
  BEGIN
    verifier_acces(p_login, p_chef_seulement => TRUE);

    v_r := lire(p_num);
    IF v_r.ACTIF = 'N' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_RESERVATION_SUPPRIMEE, TO_CHAR(p_num));
    END IF;
    IF v_r.STATUT <> 'CONFIRMEE' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_RESERV_NON_MODIFIABLE, v_r.STATUT);
    END IF;
    IF v_r.DATE_ARRIVEE <= TRUNC(SYSDATE) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ANNULATION_IMPOSSIBLE, TO_CHAR(p_num));
    END IF;

    v_remb := acompte_remboursable(p_num);
    SELECT TRIM(PrenomClt || ' ' || NomClt) INTO v_nom FROM CLIENT WHERE IdClt = v_r.IdClt;

    UPDATE RESERVATION SET STATUT = 'ANNULEE' WHERE NumReserv = p_num;

    notifier(v_r.IdClt, p_num, 'ANNULATION',
             PKG_MESSAGES.texte_annulation(v_nom, p_num, v_remb));
    COMMIT;
  END annuler;

  PROCEDURE supprimer_logique(p_login IN VARCHAR2, p_num IN NUMBER) IS
    v_r RESERVATION%ROWTYPE;
  BEGIN
    verifier_acces(p_login, p_chef_seulement => TRUE);

    BEGIN
      SELECT * INTO v_r FROM RESERVATION WHERE NumReserv = p_num;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_RESERVATION_INEXISTANTE, TO_CHAR(p_num));
    END;

    IF v_r.ACTIF = 'N' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_RESERVATION_SUPPRIMEE, TO_CHAR(p_num));
    END IF;
    IF v_r.STATUT = 'CONFIRMEE' AND v_r.DATE_ARRIVEE <= TRUNC(SYSDATE) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ANNULATION_IMPOSSIBLE, TO_CHAR(p_num));
    END IF;

    UPDATE RESERVATION SET ACTIF = 'N' WHERE NumReserv = p_num;
    COMMIT;
    PKG_MESSAGES.info('Reservation ' || p_num || ' supprimee logiquement.');
  END supprimer_logique;

  PROCEDURE annuler_non_payees IS
    v_nom VARCHAR2(200);
  BEGIN
    FOR rec IN (SELECT r.NumReserv, r.IdClt,
                       TRIM(c.PrenomClt || ' ' || c.NomClt) AS nom
                  FROM RESERVATION r JOIN CLIENT c ON c.IdClt = r.IdClt
                 WHERE r.STATUT = 'CONFIRMEE'
                   AND r.ACTIF = 'O'
                   AND r.DATE_ARRIVEE < TRUNC(SYSDATE)) LOOP
      UPDATE RESERVATION SET STATUT = 'ANNULEE' WHERE NumReserv = rec.NumReserv;
      notifier(rec.IdClt, rec.NumReserv, 'ANNULATION',
               PKG_MESSAGES.texte_annulation(rec.nom, rec.NumReserv, 0));
    END LOOP;
    COMMIT;
  END annuler_non_payees;

  PROCEDURE envoyer_rappels IS
  BEGIN
    FOR rec IN (SELECT r.NumReserv, r.IdClt, r.NumChambre, r.DATE_ARRIVEE,
                       TRIM(c.PrenomClt || ' ' || c.NomClt) AS nom
                  FROM RESERVATION r JOIN CLIENT c ON c.IdClt = r.IdClt
                 WHERE r.STATUT = 'CONFIRMEE'
                   AND r.ACTIF = 'O'
                   AND r.DATE_ARRIVEE = TRUNC(SYSDATE) + c_delai_rappel
                   AND NOT EXISTS (SELECT 1 FROM NOTIFICATION_CLIENT n
                                    WHERE n.NumReserv = r.NumReserv
                                      AND n.TypeNotif = 'RAPPEL')) LOOP
      notifier(rec.IdClt, rec.NumReserv, 'RAPPEL',
               PKG_MESSAGES.texte_rappel(rec.nom, rec.NumReserv, rec.NumChambre, rec.DATE_ARRIVEE));
    END LOOP;
    COMMIT;
  END envoyer_rappels;

  FUNCTION rechercher(p_login   IN VARCHAR2,      
                      p_num     IN NUMBER   DEFAULT NULL,
                      p_idclt   IN NUMBER   DEFAULT NULL,
                      p_chambre IN VARCHAR2 DEFAULT NULL,
                      p_debut   IN DATE     DEFAULT NULL,
                      p_fin     IN DATE     DEFAULT NULL,
                      p_statut  IN VARCHAR2 DEFAULT NULL,
                      p_mode    IN VARCHAR2 DEFAULT 'ET') RETURN SYS_REFCURSOR IS
    v_cur  SYS_REFCURSOR;
    v_mode VARCHAR2(2) := CASE WHEN UPPER(TRIM(p_mode)) = 'OU' THEN 'OU' ELSE 'ET' END;
  BEGIN
    verifier_acces(p_login, p_lecture_seulement => TRUE);
    IF (p_debut IS NULL AND p_fin IS NOT NULL)
       OR (p_debut IS NOT NULL AND p_fin IS NULL)
       OR (p_debut IS NOT NULL AND p_fin < p_debut) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_PERIODE_INVALIDE);
    END IF;
    OPEN v_cur FOR
      SELECT r.NumReserv,
             c.IdClt,
             TRIM(c.PrenomClt || ' ' || c.NomClt) AS CLIENT,
             r.NumChambre,
             r.NbrPersonne,
             r.DATE_ARRIVEE,
             r.DATE_DEPART,
             r.STATUT,
             r.ACTIF,
             r.MONTANT_TOTAL,
             r.MONTANT_RESERV
        FROM RESERVATION r
        JOIN CLIENT c ON c.IdClt = r.IdClt
       WHERE r.ACTIF = 'O'
         AND (p_statut IS NULL OR r.STATUT = UPPER(TRIM(p_statut)))
         AND (
              (v_mode = 'ET'
               AND (p_num IS NULL     OR r.NumReserv = p_num)
               AND (p_idclt IS NULL   OR r.IdClt = p_idclt)
               AND (p_chambre IS NULL OR r.NumChambre = TRIM(p_chambre))
               AND (p_debut IS NULL   OR (r.DATE_ARRIVEE <= p_fin AND r.DATE_DEPART > p_debut)))
              OR
              (v_mode = 'OU'
               AND ((p_num IS NULL AND p_idclt IS NULL AND p_chambre IS NULL AND p_debut IS NULL)
                    OR (p_num IS NOT NULL     AND r.NumReserv = p_num)
                    OR (p_idclt IS NOT NULL   AND r.IdClt = p_idclt)
                    OR (p_chambre IS NOT NULL AND r.NumChambre = TRIM(p_chambre))
                    OR (p_debut IS NOT NULL   AND r.DATE_ARRIVEE <= p_fin AND r.DATE_DEPART > p_debut)))
             )
       ORDER BY r.DATE_ARRIVEE, r.NumReserv;
    RETURN v_cur;
  END rechercher;

END PKG_RESERVATION;
/

SHOW ERRORS PACKAGE PKG_RESERVATION
SHOW ERRORS PACKAGE BODY PKG_RESERVATION

-- Mise a jour du job (uniquement s'il existe deja : script 08 execute)
BEGIN
  DBMS_SCHEDULER.SET_ATTRIBUTE(
    name      => 'JOB_SYNCHRO_STATUTS_CHAMBRES',
    attribute => 'job_action',
    value     => 'BEGIN PKG_RESERVATION.annuler_non_payees; PKG_RESERVATION.envoyer_rappels; PKG_CHAMBRE.synchroniser_statuts; END;');
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('Job non modifie (script 08 non execute ?) : ' || SQLERRM);
END;
/