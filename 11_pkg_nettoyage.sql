-- =====================================================================
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 11 : package PKG_NETTOYAGE (cas obligatoire : Gestion du Nettoyage)
-- Prerequis : script 06 (version 3, avec les codes 203xx) execute.
-- A executer avec la connexion HOTEL (F5). Rejouable (CREATE OR REPLACE).
-- ---------------------------------------------------------------------
-- Choix de conception :
--  * Droits (cf. matrice de l'enonce) :
--      CHEF RECEPTIONNISTE : affecter, planifier, annuler, modifier, consulter
--      ADMINISTRATEUR      : consulter
--      RECEPTIONNISTE      : consulter (cf. matrice)
--      FEMME DE CHAMBRE    : consulter SES nettoyages, modifier l'ETAT des siens
--  * Une ligne par chambre et par jour (cle primaire) : un second nettoyage
--    le meme jour, par le meme employe, incremente NOMBRE_NETTOYAGES, exige
--    une observation (la raison) et n'est possible qu'apres la fin du
--    premier (l'etat repart alors a PROGRAMMER).
--  * Etats dans l'ordre : PROGRAMMER -> ENCOURS -> TERMINER.
--    ANNULE = annulation logique (seulement depuis PROGRAMMER).
--  * demarrer : PROGRAMMER -> ENCOURS (femme de chambre affectee ou chef).
--  * modifier (jour meme) : etat ENCOURS -> TERMINER uniquement (cf. p.3).
--  * Maximum 5 chambres par employe et par demi-journee (MATIN / APRES_MIDI).
--  * Regle "chaque chambre nettoyee au moins une fois par jour" :
--    chambres_sans_nettoyage (controle) et planifier_jour (affectation
--    automatique equilibree entre les femmes de chambre en service).
-- =====================================================================
SET DEFINE OFF;

CREATE OR REPLACE PACKAGE PKG_NETTOYAGE AS

  PROCEDURE affecter(p_login         IN VARCHAR2,
                     p_chambre       IN VARCHAR2,
                     p_date          IN DATE,
                     p_employe       IN NUMBER,
                     p_demi_journee  IN VARCHAR2,
                     p_observation   IN VARCHAR2 DEFAULT NULL);

  PROCEDURE planifier_jour(p_login          IN  VARCHAR2,
                           p_date           IN  DATE,
                           p_nb_affectations OUT NUMBER);

  -- Planification automatique (job quotidien) : garantit une ligne de
  -- nettoyage par chambre active pour la date (sans controle de role).
  PROCEDURE garantir_nettoyage_jour(p_date IN DATE DEFAULT NULL);

  PROCEDURE modifier(p_login       IN VARCHAR2,
                     p_chambre     IN VARCHAR2,
                     p_date        IN DATE,
                     p_nombre      IN NUMBER   DEFAULT NULL,
                     p_etat        IN VARCHAR2 DEFAULT NULL,
                     p_observation IN VARCHAR2 DEFAULT NULL);

  PROCEDURE demarrer(p_login   IN VARCHAR2,
                     p_chambre IN VARCHAR2,
                     p_date    IN DATE);

  PROCEDURE annuler(p_login IN VARCHAR2, p_chambre IN VARCHAR2, p_date IN DATE);

  FUNCTION rechercher(p_login            IN VARCHAR2,
                      p_chambre          IN VARCHAR2 DEFAULT NULL,
                      p_debut            IN DATE     DEFAULT NULL,
                      p_fin              IN DATE     DEFAULT NULL,
                      p_employe          IN NUMBER   DEFAULT NULL,
                      p_etat             IN VARCHAR2 DEFAULT NULL,
                      p_avec_observation IN VARCHAR2 DEFAULT 'N') RETURN SYS_REFCURSOR;

  FUNCTION nb_nettoyages_effectues(p_login   IN VARCHAR2,
                                   p_chambre IN VARCHAR2 DEFAULT NULL,
                                   p_debut   IN DATE     DEFAULT NULL,
                                   p_fin     IN DATE     DEFAULT NULL,
                                   p_employe IN NUMBER   DEFAULT NULL) RETURN NUMBER;

  FUNCTION chambres_sans_nettoyage(p_login IN VARCHAR2,
                                   p_date  IN DATE DEFAULT NULL) RETURN SYS_REFCURSOR;

END PKG_NETTOYAGE;
/

CREATE OR REPLACE PACKAGE BODY PKG_NETTOYAGE AS

  c_max_chambres CONSTANT NUMBER := 5;

  -- -------------------------------------------------------------------
  -- Fonctions et procedures privees
  -- -------------------------------------------------------------------

  PROCEDURE identifier(p_login IN VARCHAR2, p_role OUT VARCHAR2, p_idemp OUT NUMBER) IS
  BEGIN
    SELECT u.ROLE, u.IdEmploye
      INTO p_role, p_idemp
      FROM UTILISATEUR u JOIN EMPLOYE e ON e.IdEmploye = u.IdEmploye
     WHERE u.Login = LOWER(TRIM(p_login))
       AND e.STATUT = 'ACTIF';
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_UTILISATEUR_INCONNU, p_login);
  END identifier;

  PROCEDURE exiger_chef(p_login IN VARCHAR2) IS
    v_role UTILISATEUR.ROLE%TYPE;
    v_emp  NUMBER;
  BEGIN
    identifier(p_login, v_role, v_emp);
    IF v_role <> 'CHEF RECEPTIONNISTE' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ROLE_NETTOYAGE);
    END IF;
  END exiger_chef;

  FUNCTION lire(p_chambre IN VARCHAR2, p_date IN DATE) RETURN NETTOYAGE%ROWTYPE IS
    v_n NETTOYAGE%ROWTYPE;
  BEGIN
    SELECT * INTO v_n
      FROM NETTOYAGE
     WHERE NumChambre = TRIM(p_chambre)
       AND DATE_NETTOYAGE = TRUNC(p_date);
    RETURN v_n;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_NETTOYAGE_INEXISTANT,
                         TRIM(p_chambre) || ' / ' || TO_CHAR(p_date, 'DD/MM/YYYY'));
      RETURN v_n;
  END lire;

  FUNCTION nb_chambres(p_emp IN NUMBER, p_date IN DATE, p_demi IN VARCHAR2,
                       p_exclue IN VARCHAR2 DEFAULT NULL) RETURN NUMBER IS
    v_nb NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_nb
      FROM NETTOYAGE
     WHERE IdEmploye = p_emp
       AND DATE_NETTOYAGE = p_date
       AND DEMI_JOURNEE = p_demi
       AND EtatNet <> 'ANNULE'
       AND (p_exclue IS NULL OR NumChambre <> p_exclue);
    RETURN v_nb;
  END nb_chambres;

  PROCEDURE verifier_employe(p_emp IN NUMBER) IS
    v_nb NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_nb
      FROM EMPLOYE
     WHERE IdEmploye = p_emp AND STATUT = 'ACTIF' AND POSTE = 'Femme de chambre';
    IF v_nb = 0 THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_EMPLOYE_NON_FEMME_CH, TO_CHAR(p_emp));
    END IF;
  END verifier_employe;

  -- -------------------------------------------------------------------
  -- Procedures publiques
  -- -------------------------------------------------------------------
  PROCEDURE affecter(p_login         IN VARCHAR2,
                     p_chambre       IN VARCHAR2,
                     p_date          IN DATE,
                     p_employe       IN NUMBER,
                     p_demi_journee  IN VARCHAR2,
                     p_observation   IN VARCHAR2 DEFAULT NULL) IS
    v_date    DATE := TRUNC(p_date);
    v_demi    VARCHAR2(12) := UPPER(TRIM(p_demi_journee));
    v_obs     NETTOYAGE.OBSERVATION%TYPE := SUBSTR(TRIM(p_observation), 1, 255);
    v_nb      NUMBER;
    v_n       NETTOYAGE%ROWTYPE;
    v_existe  BOOLEAN;
  BEGIN
    exiger_chef(p_login);

    IF v_date IS NULL OR v_date < TRUNC(SYSDATE) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_NETT_DATE_PASSEE);
    END IF;
    IF v_demi IS NULL OR v_demi NOT IN ('MATIN', 'APRES_MIDI') THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_DEMI_JOURNEE_INVALIDE, p_demi_journee);
    END IF;

    SELECT COUNT(*) INTO v_nb FROM CHAMBRE WHERE NumChambre = TRIM(p_chambre) AND ACTIF = 'O';
    IF v_nb = 0 THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_INEXISTANTE, p_chambre);
    END IF;

    verifier_employe(p_employe);

    BEGIN
      SELECT * INTO v_n FROM NETTOYAGE
       WHERE NumChambre = TRIM(p_chambre) AND DATE_NETTOYAGE = v_date;
      v_existe := TRUE;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        v_existe := FALSE;
    END;

    IF NOT v_existe THEN
      IF nb_chambres(p_employe, v_date, v_demi) >= c_max_chambres THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_MAX_CHAMBRES, TO_CHAR(p_employe));
      END IF;
      INSERT INTO NETTOYAGE (NumChambre, DATE_NETTOYAGE, IdEmploye, DEMI_JOURNEE,
                             NOMBRE_NETTOYAGES, OBSERVATION, EtatNet)
      VALUES (TRIM(p_chambre), v_date, p_employe, v_demi, 1, v_obs, 'PROGRAMMER');

    ELSIF v_n.EtatNet = 'ANNULE' THEN
      IF nb_chambres(p_employe, v_date, v_demi) >= c_max_chambres THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_MAX_CHAMBRES, TO_CHAR(p_employe));
      END IF;
      UPDATE NETTOYAGE
         SET IdEmploye = p_employe, DEMI_JOURNEE = v_demi, NOMBRE_NETTOYAGES = 1,
             OBSERVATION = v_obs, EtatNet = 'PROGRAMMER'
       WHERE NumChambre = TRIM(p_chambre) AND DATE_NETTOYAGE = v_date;

    ELSE
      IF v_n.IdEmploye <> p_employe THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_DEJA_AFFECTEE, TRIM(p_chambre));
      END IF;
      IF v_n.EtatNet <> 'TERMINER' THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_SECOND_NETT_IMPOSSIBLE, TRIM(p_chambre));
      END IF;
      IF v_obs IS NULL THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_RAISON_OBLIGATOIRE);
      END IF;
      IF nb_chambres(p_employe, v_date, v_demi, TRIM(p_chambre)) >= c_max_chambres THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_MAX_CHAMBRES, TO_CHAR(p_employe));
      END IF;
      UPDATE NETTOYAGE
         SET NOMBRE_NETTOYAGES = NOMBRE_NETTOYAGES + 1,
             OBSERVATION = v_obs,
             DEMI_JOURNEE = v_demi,
             EtatNet = 'PROGRAMMER'
       WHERE NumChambre = TRIM(p_chambre) AND DATE_NETTOYAGE = v_date;
    END IF;
    COMMIT;
  END affecter;

  PROCEDURE planifier_interne(p_date IN DATE, p_nb OUT NUMBER) IS
    v_date DATE := TRUNC(p_date);
    v_emp  NUMBER;
    v_demi VARCHAR2(12);
    v_nb   NUMBER := 0;
  BEGIN
    FOR ch IN (SELECT c.NumChambre
                 FROM CHAMBRE c
                WHERE c.ACTIF = 'O'
                  AND NOT EXISTS (SELECT 1 FROM NETTOYAGE n
                                   WHERE n.NumChambre = c.NumChambre
                                     AND n.DATE_NETTOYAGE = v_date
                                     AND n.EtatNet <> 'ANNULE')
                ORDER BY c.NumChambre) LOOP

      BEGIN
        SELECT IdEmploye, demi
          INTO v_emp, v_demi
          FROM (SELECT t.IdEmploye, t.demi
                  FROM (SELECT e.IdEmploye, d.demi,
                               (SELECT COUNT(*) FROM NETTOYAGE n
                                 WHERE n.IdEmploye = e.IdEmploye
                                   AND n.DATE_NETTOYAGE = v_date
                                   AND n.DEMI_JOURNEE = d.demi
                                   AND n.EtatNet <> 'ANNULE') AS nb
                          FROM EMPLOYE e
                         CROSS JOIN (SELECT 'MATIN' AS demi FROM DUAL
                                     UNION ALL
                                     SELECT 'APRES_MIDI' FROM DUAL) d
                         WHERE e.POSTE = 'Femme de chambre'
                           AND e.STATUT = 'ACTIF') t
                 WHERE t.nb < c_max_chambres
                 ORDER BY t.nb, CASE WHEN t.demi = 'MATIN' THEN 0 ELSE 1 END, t.IdEmploye)
         WHERE ROWNUM = 1;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          PKG_MESSAGES.lever(PKG_MESSAGES.E_MAX_CHAMBRES, 'planification du ' || TO_CHAR(v_date, 'DD/MM/YYYY'));
      END;

      UPDATE NETTOYAGE
         SET IdEmploye = v_emp, DEMI_JOURNEE = v_demi, NOMBRE_NETTOYAGES = 1,
             OBSERVATION = NULL, EtatNet = 'PROGRAMMER'
       WHERE NumChambre = ch.NumChambre AND DATE_NETTOYAGE = v_date;
      IF SQL%ROWCOUNT = 0 THEN
        INSERT INTO NETTOYAGE (NumChambre, DATE_NETTOYAGE, IdEmploye, DEMI_JOURNEE,
                               NOMBRE_NETTOYAGES, OBSERVATION, EtatNet)
        VALUES (ch.NumChambre, v_date, v_emp, v_demi, 1, NULL, 'PROGRAMMER');
      END IF;
      v_nb := v_nb + 1;
    END LOOP;

    p_nb := v_nb;
    COMMIT;
  END planifier_interne;

  PROCEDURE planifier_jour(p_login           IN  VARCHAR2,
                           p_date            IN  DATE,
                           p_nb_affectations OUT NUMBER) IS
  BEGIN
    exiger_chef(p_login);
    IF p_date IS NULL OR TRUNC(p_date) < TRUNC(SYSDATE) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_NETT_DATE_PASSEE);
    END IF;
    planifier_interne(p_date, p_nb_affectations);
  END planifier_jour;

  -- Appelee par le job quotidien : pas de controle de role.
  PROCEDURE garantir_nettoyage_jour(p_date IN DATE DEFAULT NULL) IS
    v_nb   NUMBER;
    v_date DATE := TRUNC(NVL(p_date, SYSDATE));
  BEGIN
    IF v_date < TRUNC(SYSDATE) THEN
      RETURN;  -- aucune planification retrospective
    END IF;
    planifier_interne(v_date, v_nb);
  END garantir_nettoyage_jour;

  PROCEDURE modifier(p_login       IN VARCHAR2,p_chambre     IN VARCHAR2,p_date        IN DATE,p_nombre      IN NUMBER   DEFAULT NULL,p_etat        IN VARCHAR2 DEFAULT NULL,p_observation IN VARCHAR2 DEFAULT NULL) IS
    v_role UTILISATEUR.ROLE%TYPE;v_emp  NUMBER;v_n    NETTOYAGE%ROWTYPE;v_nb   NUMBER;v_obs  NETTOYAGE.OBSERVATION%TYPE;v_etat NETTOYAGE.EtatNet%TYPE;v_new  VARCHAR2(20);
  BEGIN
    identifier(p_login, v_role, v_emp);
    IF v_role NOT IN ('CHEF RECEPTIONNISTE', 'FEMME DE CHAMBRE') THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ROLE_NETTOYAGE);
    END IF;
    v_n := lire(p_chambre, p_date);
    IF v_n.EtatNet = 'ANNULE' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_NETT_ANNULE, TRIM(p_chambre));
    END IF;
    IF v_n.DATE_NETTOYAGE <> TRUNC(SYSDATE) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_JOUR_MEME_SEULEMENT, TO_CHAR(v_n.DATE_NETTOYAGE, 'DD/MM/YYYY'));
    END IF;
    IF v_role = 'FEMME DE CHAMBRE' THEN
      IF v_n.IdEmploye <> v_emp THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_NETT_AUTRUI);
      END IF;
      IF p_nombre IS NOT NULL OR p_observation IS NOT NULL THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_ROLE_NETTOYAGE);
      END IF;
    END IF;
    IF p_nombre IS NOT NULL AND (p_nombre < 1 OR p_nombre <> TRUNC(p_nombre)) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_NOMBRE_INVALIDE, TO_CHAR(p_nombre));
    END IF;
    v_nb  := NVL(p_nombre, v_n.NOMBRE_NETTOYAGES);
    v_obs := NVL(SUBSTR(TRIM(p_observation), 1, 255), v_n.OBSERVATION);
    IF v_nb > 1 AND v_obs IS NULL THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_RAISON_OBLIGATOIRE);
    END IF;
    v_etat := v_n.EtatNet;
    IF p_etat IS NOT NULL THEN
      v_new := UPPER(TRIM(p_etat));
      IF v_new <> v_etat THEN
        -- p.3 : la modification ne peut faire passer l'etat que de ENCOURS a TERMINER.
        IF NOT (v_etat = 'ENCOURS' AND v_new = 'TERMINER') THEN
          PKG_MESSAGES.lever(PKG_MESSAGES.E_TRANSITION_INTERDITE, v_etat || ' -> ' || v_new);
        END IF;
        v_etat := v_new;
      END IF;
    END IF;
    UPDATE NETTOYAGE
       SET NOMBRE_NETTOYAGES = v_nb,
           OBSERVATION = v_obs,
           EtatNet = v_etat
     WHERE NumChambre = v_n.NumChambre AND DATE_NETTOYAGE = v_n.DATE_NETTOYAGE;
    COMMIT;
  END modifier;

  PROCEDURE demarrer(p_login   IN VARCHAR2,
                     p_chambre IN VARCHAR2,
                     p_date    IN DATE) IS
    v_role UTILISATEUR.ROLE%TYPE;
    v_emp  NUMBER;
    v_n    NETTOYAGE%ROWTYPE;
  BEGIN
    identifier(p_login, v_role, v_emp);
    IF v_role NOT IN ('CHEF RECEPTIONNISTE', 'FEMME DE CHAMBRE') THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ROLE_NETTOYAGE);
    END IF;

    v_n := lire(p_chambre, p_date);

    IF v_n.EtatNet = 'ANNULE' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_NETT_ANNULE, TRIM(p_chambre));
    END IF;
    IF v_n.DATE_NETTOYAGE <> TRUNC(SYSDATE) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_JOUR_MEME_SEULEMENT, TO_CHAR(v_n.DATE_NETTOYAGE, 'DD/MM/YYYY'));
    END IF;
    IF v_role = 'FEMME DE CHAMBRE' AND v_n.IdEmploye <> v_emp THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_NETT_AUTRUI);
    END IF;
    IF v_n.EtatNet <> 'PROGRAMMER' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_TRANSITION_INTERDITE, v_n.EtatNet || ' -> ENCOURS');
    END IF;

    UPDATE NETTOYAGE SET EtatNet = 'ENCOURS'
     WHERE NumChambre = v_n.NumChambre AND DATE_NETTOYAGE = v_n.DATE_NETTOYAGE;
    COMMIT;
  END demarrer;

  PROCEDURE annuler(p_login IN VARCHAR2, p_chambre IN VARCHAR2, p_date IN DATE) IS
    v_n NETTOYAGE%ROWTYPE;
  BEGIN
    exiger_chef(p_login);

    v_n := lire(p_chambre, p_date);
    IF v_n.EtatNet = 'ANNULE' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_NETT_ANNULE, TRIM(p_chambre));
    END IF;
    IF v_n.DATE_NETTOYAGE < TRUNC(SYSDATE) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_NETT_DATE_PASSEE);
    END IF;
    IF v_n.EtatNet <> 'PROGRAMMER' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ANNULATION_NETT, v_n.EtatNet);
    END IF;

    UPDATE NETTOYAGE SET EtatNet = 'ANNULE'
     WHERE NumChambre = v_n.NumChambre AND DATE_NETTOYAGE = v_n.DATE_NETTOYAGE;
    COMMIT;
  END annuler;

  FUNCTION rechercher(p_login            IN VARCHAR2,
                      p_chambre          IN VARCHAR2 DEFAULT NULL,
                      p_debut            IN DATE     DEFAULT NULL,
                      p_fin              IN DATE     DEFAULT NULL,
                      p_employe          IN NUMBER   DEFAULT NULL,
                      p_etat             IN VARCHAR2 DEFAULT NULL,
                      p_avec_observation IN VARCHAR2 DEFAULT 'N') RETURN SYS_REFCURSOR IS
    v_role   UTILISATEUR.ROLE%TYPE;
    v_emp    NUMBER;
    v_filtre NUMBER;
    v_cur    SYS_REFCURSOR;
  BEGIN
    identifier(p_login, v_role, v_emp);
    IF v_role NOT IN ('ADMINISTRATEUR', 'CHEF RECEPTIONNISTE',
                      'RECEPTIONNISTE', 'FEMME DE CHAMBRE') THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ROLE_NETTOYAGE);
    END IF;
    IF p_debut IS NOT NULL AND p_fin IS NOT NULL AND p_fin < p_debut THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_PERIODE_INVALIDE);
    END IF;

    v_filtre := CASE WHEN v_role = 'FEMME DE CHAMBRE' THEN v_emp ELSE p_employe END;

    OPEN v_cur FOR
      SELECT n.NumChambre,
             n.DATE_NETTOYAGE,
             n.IdEmploye,
             TRIM(e.PrenomEmp || ' ' || e.NomEmp) AS NOM_EMPLOYE,
             n.DEMI_JOURNEE,
             n.NOMBRE_NETTOYAGES,
             n.OBSERVATION,
             n.EtatNet
        FROM NETTOYAGE n
        JOIN EMPLOYE e ON e.IdEmploye = n.IdEmploye
       WHERE (p_chambre IS NULL OR n.NumChambre = TRIM(p_chambre))
         AND (p_debut IS NULL   OR n.DATE_NETTOYAGE >= TRUNC(p_debut))
         AND (p_fin IS NULL     OR n.DATE_NETTOYAGE <= TRUNC(p_fin))
         AND (v_filtre IS NULL  OR n.IdEmploye = v_filtre)
         AND (p_etat IS NULL    OR n.EtatNet = UPPER(TRIM(p_etat)))
         AND (NVL(UPPER(p_avec_observation), 'N') <> 'O' OR n.OBSERVATION IS NOT NULL)
       ORDER BY n.DATE_NETTOYAGE DESC, n.NumChambre;
    RETURN v_cur;
  END rechercher;

  -- CORRECTION 2 : réceptionniste autorisé à consulter
  FUNCTION nb_nettoyages_effectues(p_login   IN VARCHAR2,
                                   p_chambre IN VARCHAR2 DEFAULT NULL,
                                   p_debut   IN DATE     DEFAULT NULL,
                                   p_fin     IN DATE     DEFAULT NULL,
                                   p_employe IN NUMBER   DEFAULT NULL) RETURN NUMBER IS
    v_role   UTILISATEUR.ROLE%TYPE;
    v_emp    NUMBER;
    v_filtre NUMBER;
    v_total  NUMBER;
  BEGIN
    identifier(p_login, v_role, v_emp);
    -- Consultation : admin, chef, receptionniste, femme de chambre
    IF v_role NOT IN ('ADMINISTRATEUR', 'CHEF RECEPTIONNISTE',
                      'RECEPTIONNISTE', 'FEMME DE CHAMBRE') THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ROLE_NETTOYAGE);
    END IF;
    v_filtre := CASE WHEN v_role = 'FEMME DE CHAMBRE' THEN v_emp ELSE p_employe END;

    SELECT NVL(SUM(NOMBRE_NETTOYAGES), 0) INTO v_total
      FROM NETTOYAGE
     WHERE EtatNet = 'TERMINER'
       AND (p_chambre IS NULL OR NumChambre = TRIM(p_chambre))
       AND (p_debut IS NULL   OR DATE_NETTOYAGE >= TRUNC(p_debut))
       AND (p_fin IS NULL     OR DATE_NETTOYAGE <= TRUNC(p_fin))
       AND (v_filtre IS NULL  OR IdEmploye = v_filtre);
    RETURN v_total;
  END nb_nettoyages_effectues;

  -- CORRECTION 3 : réceptionniste autorisé à consulter
  FUNCTION chambres_sans_nettoyage(p_login IN VARCHAR2,
                                   p_date  IN DATE DEFAULT NULL) RETURN SYS_REFCURSOR IS
    v_role UTILISATEUR.ROLE%TYPE;
    v_emp  NUMBER;
    v_date DATE := TRUNC(NVL(p_date, SYSDATE));
    v_cur  SYS_REFCURSOR;
  BEGIN
    identifier(p_login, v_role, v_emp);
    -- Consultation : admin, chef, receptionniste
    IF v_role NOT IN ('ADMINISTRATEUR', 'CHEF RECEPTIONNISTE', 'RECEPTIONNISTE') THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_ROLE_NETTOYAGE);
    END IF;

    OPEN v_cur FOR
      SELECT c.NumChambre, c.TypeChambre, c.STATUT
        FROM CHAMBRE c
       WHERE c.ACTIF = 'O'
         AND NOT EXISTS (SELECT 1 FROM NETTOYAGE n
                          WHERE n.NumChambre = c.NumChambre
                            AND n.DATE_NETTOYAGE = v_date
                            AND n.EtatNet <> 'ANNULE')
       ORDER BY c.NumChambre;
    RETURN v_cur;
  END chambres_sans_nettoyage;

END PKG_NETTOYAGE;
/

SHOW ERRORS PACKAGE PKG_NETTOYAGE
SHOW ERRORS PACKAGE BODY PKG_NETTOYAGE

-- ---------------------------------------------------------------------
-- Mise a jour du job quotidien : ajout de la planification automatique
-- des nettoyages (regle "chaque chambre nettoyee au moins une fois/jour").
-- Le job est cree par le script 08 ; si absent, on ignore.
-- ---------------------------------------------------------------------
BEGIN
  DBMS_SCHEDULER.SET_ATTRIBUTE(
    name      => 'JOB_SYNCHRO_STATUTS_CHAMBRES',
    attribute => 'job_action',
    value     => 'BEGIN PKG_RESERVATION.annuler_non_payees; PKG_RESERVATION.envoyer_rappels; PKG_CHAMBRE.synchroniser_statuts; PKG_NETTOYAGE.garantir_nettoyage_jour; END;');
EXCEPTION
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('Job non modifie (script 08 non execute ?) : ' || SQLERRM);
END;
/

-- =====================================================================
-- JEUX D'ESSAI (a lancer un par un, en decommentant)
-- Logins de test : sgharbi (chef receptionniste), mtrabelsi (administrateur),
-- wjlassi (receptionniste). Les femmes de chambre sont retrouvees par requete.
-- A LANCER LE JOUR MEME (les dates sont relatives a SYSDATE) : la
-- modification n'est possible que le jour du nettoyage.
-- =====================================================================
/*
SET SERVEROUTPUT ON;

-- 1. Planification automatique du jour : les 15 chambres sont affectees
--    (limite de 5 par employe et par demi-journee respectee)
DECLARE
  v_nb NUMBER;
BEGIN
  PKG_NETTOYAGE.planifier_jour('sgharbi', TRUNC(SYSDATE), v_nb);
  DBMS_OUTPUT.PUT_LINE(v_nb || ' chambres affectees');
END;
/
-- Relance : plus rien a affecter (0 chambre)
DECLARE
  v_nb NUMBER;
BEGIN
  PKG_NETTOYAGE.planifier_jour('sgharbi', TRUNC(SYSDATE), v_nb);
  DBMS_OUTPUT.PUT_LINE(v_nb || ' chambres affectees');
END;
/

-- 2. Chambres sans nettoyage le lendemain (les 15 chambres)
VAR rc REFCURSOR
EXEC :rc := PKG_NETTOYAGE.chambres_sans_nettoyage('sgharbi', TRUNC(SYSDATE) + 1);
PRINT rc

-- 3. Affectation manuelle, puis limite de 5 chambres (le 6e echoue : ORA-20306)
DECLARE
  v_emp NUMBER;
  v_i   NUMBER := 0;
BEGIN
  SELECT IdEmploye INTO v_emp FROM EMPLOYE WHERE EmailEmp = 'fatma.benyoussef@gesthotel.tn';
  FOR r IN (SELECT NumChambre FROM CHAMBRE ORDER BY NumChambre) LOOP
    v_i := v_i + 1;
    EXIT WHEN v_i > 6;
    PKG_NETTOYAGE.affecter('sgharbi', r.NumChambre, TRUNC(SYSDATE) + 1, v_emp, 'MATIN');
  END LOOP;
END;
/

-- 4. Role non autorise : un receptionniste ne peut pas affecter (ORA-20312)
DECLARE
  v_emp NUMBER;
BEGIN
  SELECT IdEmploye INTO v_emp FROM EMPLOYE WHERE EmailEmp = 'fatma.benyoussef@gesthotel.tn';
  PKG_NETTOYAGE.affecter('wjlassi', '305', TRUNC(SYSDATE) + 2, v_emp, 'MATIN');
END;
/

-- 5. Employe inactif (Khadija Nasri) : affectation refusee (ORA-20302)
DECLARE
  v_emp NUMBER;
BEGIN
  SELECT IdEmploye INTO v_emp FROM EMPLOYE WHERE EmailEmp = 'khadija.nasri@gesthotel.tn';
  PKG_NETTOYAGE.affecter('sgharbi', '305', TRUNC(SYSDATE) + 2, v_emp, 'MATIN');
END;
/

-- 6. Etat : la femme de chambre responsable de la chambre 204 aujourd'hui
--    la demarre (PROGRAMMER -> ENCOURS) puis la termine (ENCOURS -> TERMINER) ;
--    modifier ne peut pas faire PROGRAMMER -> ENCOURS (ORA-20310)
DECLARE
  v_login VARCHAR2(20);
  v_nb    NUMBER;
BEGIN
  PKG_NETTOYAGE.planifier_jour('sgharbi', TRUNC(SYSDATE), v_nb);  -- garantit une ligne pour aujourd'hui
  SELECT u.Login INTO v_login
    FROM NETTOYAGE n JOIN UTILISATEUR u ON u.IdEmploye = n.IdEmploye
   WHERE n.NumChambre = '204' AND n.DATE_NETTOYAGE = TRUNC(SYSDATE);
  PKG_NETTOYAGE.demarrer(v_login, '204', TRUNC(SYSDATE));
  PKG_NETTOYAGE.modifier(v_login, '204', TRUNC(SYSDATE), p_etat => 'TERMINER');
  DBMS_OUTPUT.PUT_LINE('204 : nettoyage termine par ' || v_login);
END;
/
-- Retour en arriere interdit : TERMINER vers ENCOURS (ORA-20310)
DECLARE
  v_login VARCHAR2(20);
BEGIN
  SELECT u.Login INTO v_login
    FROM NETTOYAGE n JOIN UTILISATEUR u ON u.IdEmploye = n.IdEmploye
   WHERE n.NumChambre = '204' AND n.DATE_NETTOYAGE = TRUNC(SYSDATE);
  PKG_NETTOYAGE.modifier(v_login, '204', TRUNC(SYSDATE), p_etat => 'ENCOURS');
END;
/

-- 7. Le chef ajoute un second passage avec la raison (NOMBRE = 2) ;
--    sans observation il est refuse (ORA-20305)
BEGIN
  PKG_NETTOYAGE.modifier('sgharbi', '204', TRUNC(SYSDATE), p_nombre => 2);
END;
/
BEGIN
  PKG_NETTOYAGE.modifier('sgharbi', '204', TRUNC(SYSDATE), p_nombre => 2,
                         p_observation => 'Deuxieme passage : demande du client');
END;
/

-- 8. Annulation logique : chambre 305 encore PROGRAMMER, puis chambre 204 deja TERMINER (ORA-20313)
BEGIN
  PKG_NETTOYAGE.annuler('sgharbi', '305', TRUNC(SYSDATE));
END;
/
BEGIN
  PKG_NETTOYAGE.annuler('sgharbi', '204', TRUNC(SYSDATE));
END;
/

-- 9. Consultation : nettoyages de la chambre 204, nettoyages avec observation,
--    puis nombre de nettoyages effectues du 02 au 04/12
EXEC :rc := PKG_NETTOYAGE.rechercher('sgharbi', p_chambre => '204');
PRINT rc
EXEC :rc := PKG_NETTOYAGE.rechercher('mtrabelsi', p_avec_observation => 'O');
PRINT rc
SELECT PKG_NETTOYAGE.nb_nettoyages_effectues('sgharbi', NULL, DATE '2026-12-02', DATE '2026-12-04', NULL) AS nb_effectues
FROM DUAL;

-- 10. Une femme de chambre ne voit que ses propres nettoyages
DECLARE
  v_login VARCHAR2(20);
BEGIN
  SELECT Login INTO v_login FROM UTILISATEUR WHERE Login = 'fbenyoussef';
END;
/
EXEC :rc := PKG_NETTOYAGE.rechercher('fbenyoussef');
PRINT rc
*/
