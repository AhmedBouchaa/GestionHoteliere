-- =====================================================================
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 07 : package PKG_CHAMBRE (cas d'utilisation : Gestion des Chambres)
-- Prerequis : script 06 (PKG_MESSAGES) execute.
-- A executer avec la connexion HOTEL (F5). Rejouable (CREATE OR REPLACE).
-- ---------------------------------------------------------------------
-- Notes de conception :
--  * Les statuts OCCUPEE et DISPONIBLE (debut et fin de sejour) sont geres
--    par un trigger sur RESERVATION (script suivant). Ce package ne gere
--    manuellement que le passage en MAINTENANCE et le retour a DISPONIBLE.
--  * Suppression = suppression logique (ACTIF = 'N').
--  * Gestion des Chambres (matrice) : le CHEF RECEPTIONNISTE (chef du
--    personnel) cree, modifie, supprime et gere la maintenance ; tout
--    employe actif (dont la FEMME DE CHAMBRE) peut consulter.
--  * Chaque procedure qui modifie les donnees fait un COMMIT, pour pouvoir
--    etre appelee telle quelle depuis Java.
--  * synchroniser_statuts est reservee au job systeme : pas de controle de
--    role pour qu'elle puisse etre appelee par DBMS_SCHEDULER.
-- =====================================================================
SET DEFINE OFF;

CREATE OR REPLACE PACKAGE PKG_CHAMBRE AS

  PROCEDURE ajouter(p_login    IN VARCHAR2,
                    p_num      IN VARCHAR2,
                    p_type     IN VARCHAR2,
                    p_capacite IN NUMBER,
                    p_position IN VARCHAR2,
                    p_prix     IN NUMBER);

  PROCEDURE modifier(p_login    IN VARCHAR2,
                     p_num      IN VARCHAR2,
                     p_type     IN VARCHAR2 DEFAULT NULL,
                     p_capacite IN NUMBER   DEFAULT NULL,
                     p_position IN VARCHAR2 DEFAULT NULL,
                     p_prix     IN NUMBER   DEFAULT NULL);

  PROCEDURE supprimer(p_login IN VARCHAR2,
                      p_num   IN VARCHAR2);

  PROCEDURE declarer_maintenance(p_login IN VARCHAR2,
                                 p_num   IN VARCHAR2);
  PROCEDURE fin_maintenance(p_login IN VARCHAR2,
                            p_num   IN VARCHAR2);

  PROCEDURE ajouter_equipement(p_login IN VARCHAR2,
                               p_num   IN VARCHAR2,
                               p_id_equip IN NUMBER);
  PROCEDURE retirer_equipement(p_login IN VARCHAR2,
                               p_num   IN VARCHAR2,
                               p_id_equip IN NUMBER);

  PROCEDURE synchroniser_statuts;

  FUNCTION est_disponible(p_login IN VARCHAR2,
                          p_num   IN VARCHAR2,
                          p_debut IN DATE,
                          p_fin   IN DATE) RETURN NUMBER;

  FUNCTION rechercher(p_login        IN VARCHAR2,
                      p_num          IN VARCHAR2 DEFAULT NULL,
                      p_type         IN VARCHAR2 DEFAULT NULL,
                      p_position     IN VARCHAR2 DEFAULT NULL,
                      p_statut       IN VARCHAR2 DEFAULT NULL,
                      p_capacite_min IN NUMBER   DEFAULT NULL,
                      p_equipement   IN VARCHAR2 DEFAULT NULL,
                      p_debut        IN DATE     DEFAULT NULL,
                      p_fin          IN DATE     DEFAULT NULL) RETURN SYS_REFCURSOR;

END PKG_CHAMBRE;
/

CREATE OR REPLACE PACKAGE BODY PKG_CHAMBRE AS

  -- -------------------------------------------------------------------
  -- Fonctions et procedures privees
  -- -------------------------------------------------------------------

  -- Valide le login (employe ACTIF) et, en ecriture, le role autorise.
  --   * p_ecriture = TRUE  : CHEF RECEPTIONNISTE uniquement
  --   * p_ecriture = FALSE : tout employe actif (consultation)
  PROCEDURE verifier_role(p_login    IN VARCHAR2,
                          p_ecriture IN BOOLEAN DEFAULT FALSE) IS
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

    IF p_ecriture AND v_role <> 'CHEF RECEPTIONNISTE' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_ROLE);
    END IF;
  END verifier_role;

  FUNCTION lire(p_num IN VARCHAR2) RETURN CHAMBRE%ROWTYPE IS
    v_ch CHAMBRE%ROWTYPE;
  BEGIN
    SELECT * INTO v_ch
    FROM CHAMBRE
    WHERE NumChambre = TRIM(p_num) AND ACTIF = 'O';
    RETURN v_ch;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_INEXISTANTE, p_num);
      RETURN v_ch;
  END lire;

  PROCEDURE valider(p_type IN VARCHAR2, p_capacite IN NUMBER,
                    p_position IN VARCHAR2, p_prix IN NUMBER) IS
  BEGIN
    IF p_type IS NULL OR p_type NOT IN ('SIMPLE', 'DOUBLE', 'TWIN', 'FAMILIALE', 'SUITE') THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_TYPE_INVALIDE, p_type);
    END IF;
    IF p_capacite IS NULL OR p_capacite < 1 OR p_capacite <> TRUNC(p_capacite) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_CAPACITE, TO_CHAR(p_capacite));
    END IF;
    IF p_position IS NULL OR p_position NOT IN ('FACE_MER', 'VUE_PARTIELLE', 'SANS_VUE') THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_POSITION, p_position);
    END IF;
    IF p_prix IS NULL OR p_prix < 0 THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_PRIX, TO_CHAR(p_prix));
    END IF;
  END valider;

  -- -------------------------------------------------------------------
  -- Procedures publiques
  -- -------------------------------------------------------------------
  PROCEDURE ajouter(p_login    IN VARCHAR2,
                    p_num      IN VARCHAR2,
                    p_type     IN VARCHAR2,
                    p_capacite IN NUMBER,
                    p_position IN VARCHAR2,
                    p_prix     IN NUMBER) IS
    v_num  CHAMBRE.NumChambre%TYPE := TRIM(p_num);
    v_type VARCHAR2(30) := UPPER(TRIM(p_type));
    v_pos  VARCHAR2(20) := UPPER(TRIM(p_position));
    v_nb   NUMBER;
  BEGIN
    verifier_role(p_login, p_ecriture => TRUE);
    valider(v_type, p_capacite, v_pos, p_prix);

    SELECT COUNT(*) INTO v_nb FROM CHAMBRE WHERE NumChambre = v_num;
    IF v_num IS NULL OR v_nb > 0 THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_NUM_UTILISE, v_num);
    END IF;

    INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT, ACTIF)
    VALUES (v_num, v_type, p_capacite, v_pos, p_prix, 'DISPONIBLE', 'O');
    COMMIT;
  END ajouter;

  PROCEDURE modifier(p_login    IN VARCHAR2,
                     p_num      IN VARCHAR2,
                     p_type     IN VARCHAR2 DEFAULT NULL,
                     p_capacite IN NUMBER   DEFAULT NULL,
                     p_position IN VARCHAR2 DEFAULT NULL,
                     p_prix     IN NUMBER   DEFAULT NULL) IS
    v_ch   CHAMBRE%ROWTYPE;
    v_type VARCHAR2(30);
    v_cap  NUMBER;
    v_pos  VARCHAR2(20);
    v_prix NUMBER;
    v_nb   NUMBER;
  BEGIN
    verifier_role(p_login, p_ecriture => TRUE);
    v_ch   := lire(p_num);
    v_type := NVL(UPPER(TRIM(p_type)), v_ch.TypeChambre);
    v_cap  := NVL(p_capacite, v_ch.CAPACITE);
    v_pos  := NVL(UPPER(TRIM(p_position)), v_ch.POSITION_MER);
    v_prix := NVL(p_prix, v_ch.PRIX_NUIT);

    valider(v_type, v_cap, v_pos, v_prix);

    SELECT COUNT(*) INTO v_nb
    FROM RESERVATION
    WHERE NumChambre = v_ch.NumChambre
      AND STATUT = 'CONFIRMEE'
      AND ACTIF = 'O'
      AND DATE_DEPART >= TRUNC(SYSDATE)
      AND NbrPersonne > v_cap;
    IF v_nb > 0 THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CAPACITE_RESERVATION, v_ch.NumChambre);
    END IF;

    UPDATE CHAMBRE
       SET TypeChambre = v_type,
           CAPACITE    = v_cap,
           POSITION_MER = v_pos,
           PRIX_NUIT   = v_prix
     WHERE NumChambre = v_ch.NumChambre;
    COMMIT;
  END modifier;

  PROCEDURE supprimer(p_login IN VARCHAR2,
                      p_num   IN VARCHAR2) IS
    v_ch CHAMBRE%ROWTYPE;
    v_nb NUMBER;
  BEGIN
    verifier_role(p_login, p_ecriture => TRUE);
    v_ch := lire(p_num);

    SELECT COUNT(*) INTO v_nb
    FROM RESERVATION
    WHERE NumChambre = v_ch.NumChambre
      AND STATUT = 'CONFIRMEE'
      AND ACTIF = 'O'
      AND DATE_DEPART >= TRUNC(SYSDATE);
    IF v_nb > 0 THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_SUPPR_IMPOSS, v_ch.NumChambre);
    END IF;

    UPDATE CHAMBRE SET ACTIF = 'N' WHERE NumChambre = v_ch.NumChambre;
    COMMIT;
  END supprimer;

  PROCEDURE declarer_maintenance(p_login IN VARCHAR2,
                                 p_num   IN VARCHAR2) IS
    v_ch CHAMBRE%ROWTYPE;
  BEGIN
    verifier_role(p_login, p_ecriture => TRUE);
    v_ch := lire(p_num);
    IF v_ch.STATUT = 'OCCUPEE' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CHAMBRE_OCCUPEE, v_ch.NumChambre);
    END IF;
    UPDATE CHAMBRE SET STATUT = 'MAINTENANCE' WHERE NumChambre = v_ch.NumChambre;
    COMMIT;
  END declarer_maintenance;

  PROCEDURE fin_maintenance(p_login IN VARCHAR2,
                            p_num   IN VARCHAR2) IS
    v_ch CHAMBRE%ROWTYPE;
  BEGIN
    verifier_role(p_login, p_ecriture => TRUE);
    v_ch := lire(p_num);
    IF v_ch.STATUT <> 'MAINTENANCE' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_PAS_EN_MAINTENANCE, v_ch.NumChambre);
    END IF;
    UPDATE CHAMBRE SET STATUT = 'DISPONIBLE' WHERE NumChambre = v_ch.NumChambre;
    COMMIT;
  END fin_maintenance;

  PROCEDURE ajouter_equipement(p_login IN VARCHAR2,
                               p_num   IN VARCHAR2,
                               p_id_equip IN NUMBER) IS
    v_ch CHAMBRE%ROWTYPE;
    v_nb NUMBER;
  BEGIN
    verifier_role(p_login, p_ecriture => TRUE);
    v_ch := lire(p_num);

    SELECT COUNT(*) INTO v_nb FROM EQUIPEMENT WHERE IdEquip = p_id_equip;
    IF v_nb = 0 THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_EQUIP_INEXISTANT, TO_CHAR(p_id_equip));
    END IF;

    SELECT COUNT(*) INTO v_nb
    FROM CHAMBRE_EQUIPEMENT
    WHERE NumChambre = v_ch.NumChambre AND IdEquip = p_id_equip;
    IF v_nb > 0 THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_EQUIP_DEJA_ASSOCIE, TO_CHAR(p_id_equip));
    END IF;

    INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
    VALUES (v_ch.NumChambre, p_id_equip);
    COMMIT;
  END ajouter_equipement;

  PROCEDURE retirer_equipement(p_login IN VARCHAR2,
                               p_num   IN VARCHAR2,
                               p_id_equip IN NUMBER) IS
    v_ch CHAMBRE%ROWTYPE;
  BEGIN
    verifier_role(p_login, p_ecriture => TRUE);
    v_ch := lire(p_num);
    DELETE FROM CHAMBRE_EQUIPEMENT
    WHERE NumChambre = v_ch.NumChambre AND IdEquip = p_id_equip;
    IF SQL%ROWCOUNT = 0 THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_EQUIP_NON_ASSOCIE, TO_CHAR(p_id_equip));
    END IF;
    COMMIT;
  END retirer_equipement;

  PROCEDURE synchroniser_statuts IS
  BEGIN
    -- 1. Fin de sejour : CONFIRMEE dont la date de depart est atteinte
    --    -> TERMINEE (le trigger du script 08 libere la chambre)
    UPDATE RESERVATION
       SET STATUT = 'TERMINEE'
     WHERE STATUT = 'CONFIRMEE'
       AND ACTIF = 'O'
       AND DATE_DEPART <= TRUNC(SYSDATE);

    -- 2. Debut de sejour : chambre DISPONIBLE avec un sejour en cours
    UPDATE CHAMBRE c
       SET c.STATUT = 'OCCUPEE'
     WHERE c.ACTIF = 'O'
       AND c.STATUT = 'DISPONIBLE'
       AND EXISTS (SELECT 1 FROM RESERVATION r
                     WHERE r.NumChambre = c.NumChambre
                       AND r.STATUT = 'CONFIRMEE'
                       AND r.ACTIF = 'O'
                       AND r.DATE_ARRIVEE <= TRUNC(SYSDATE)
                       AND r.DATE_DEPART  >  TRUNC(SYSDATE));

    -- 3. Securite : chambre OCCUPEE sans sejour en cours -> DISPONIBLE
    UPDATE CHAMBRE c
       SET c.STATUT = 'DISPONIBLE'
     WHERE c.STATUT = 'OCCUPEE'
       AND NOT EXISTS (SELECT 1 FROM RESERVATION r
                         WHERE r.NumChambre = c.NumChambre
                           AND r.STATUT = 'CONFIRMEE'
                           AND r.ACTIF = 'O'
                           AND r.DATE_ARRIVEE <= TRUNC(SYSDATE)
                           AND r.DATE_DEPART  >  TRUNC(SYSDATE));
    COMMIT;
  END synchroniser_statuts;

  FUNCTION est_disponible(p_login IN VARCHAR2,
                          p_num   IN VARCHAR2,
                          p_debut IN DATE,
                          p_fin   IN DATE) RETURN NUMBER IS
    v_ch CHAMBRE%ROWTYPE;
    v_nb NUMBER;
  BEGIN
    verifier_role(p_login, p_ecriture => FALSE);
    IF p_debut IS NULL OR p_fin IS NULL OR p_fin <= p_debut THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_PERIODE_INVALIDE);
    END IF;

    v_ch := lire(p_num);

    IF v_ch.STATUT = 'MAINTENANCE' AND p_debut <= TRUNC(SYSDATE) THEN
      RETURN 0;
    END IF;

    SELECT COUNT(*) INTO v_nb
    FROM RESERVATION
    WHERE NumChambre = v_ch.NumChambre
      AND STATUT = 'CONFIRMEE'
      AND ACTIF = 'O'
      AND DATE_ARRIVEE < p_fin
      AND DATE_DEPART  > p_debut;

    IF v_nb > 0 THEN
      RETURN 0;
    END IF;
    RETURN 1;
  END est_disponible;

  FUNCTION rechercher(p_login        IN VARCHAR2,
                      p_num          IN VARCHAR2 DEFAULT NULL,
                      p_type         IN VARCHAR2 DEFAULT NULL,
                      p_position     IN VARCHAR2 DEFAULT NULL,
                      p_statut       IN VARCHAR2 DEFAULT NULL,
                      p_capacite_min IN NUMBER   DEFAULT NULL,
                      p_equipement   IN VARCHAR2 DEFAULT NULL,
                      p_debut        IN DATE     DEFAULT NULL,
                      p_fin          IN DATE     DEFAULT NULL) RETURN SYS_REFCURSOR IS
    v_cur SYS_REFCURSOR;
  BEGIN
    verifier_role(p_login, p_ecriture => FALSE);
    IF (p_debut IS NULL AND p_fin IS NOT NULL)
       OR (p_debut IS NOT NULL AND p_fin IS NULL)
       OR (p_debut IS NOT NULL AND p_fin <= p_debut) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_PERIODE_INVALIDE);
    END IF;

    OPEN v_cur FOR
      SELECT c.NumChambre,
             c.TypeChambre,
             c.CAPACITE,
             c.POSITION_MER,
             c.PRIX_NUIT,
             c.STATUT,
             (SELECT LISTAGG(e.LibelleEquip, ', ') WITHIN GROUP (ORDER BY e.LibelleEquip)
                FROM CHAMBRE_EQUIPEMENT ce
                JOIN EQUIPEMENT e ON e.IdEquip = ce.IdEquip
               WHERE ce.NumChambre = c.NumChambre) AS EQUIPEMENTS
        FROM CHAMBRE c
       WHERE c.ACTIF = 'O'
         AND (p_num IS NULL          OR c.NumChambre = TRIM(p_num))
         AND (p_type IS NULL         OR c.TypeChambre = UPPER(TRIM(p_type)))
         AND (p_position IS NULL     OR c.POSITION_MER = UPPER(TRIM(p_position)))
         AND (p_statut IS NULL       OR c.STATUT = UPPER(TRIM(p_statut)))
         AND (p_capacite_min IS NULL OR c.CAPACITE >= p_capacite_min)
         AND (p_equipement IS NULL OR EXISTS
                (SELECT 1
                   FROM CHAMBRE_EQUIPEMENT ce2
                   JOIN EQUIPEMENT e2 ON e2.IdEquip = ce2.IdEquip
                  WHERE ce2.NumChambre = c.NumChambre
                    AND UPPER(e2.LibelleEquip) LIKE '%' || UPPER(TRIM(p_equipement)) || '%'))
         AND (p_debut IS NULL OR
                (NOT EXISTS
                    (SELECT 1
                       FROM RESERVATION r
                      WHERE r.NumChambre = c.NumChambre
                        AND r.STATUT = 'CONFIRMEE'
                        AND r.ACTIF = 'O'
                        AND r.DATE_ARRIVEE < p_fin
                        AND r.DATE_DEPART  > p_debut)
                 AND NOT (c.STATUT = 'MAINTENANCE' AND p_debut <= TRUNC(SYSDATE))))
       ORDER BY c.NumChambre;

    RETURN v_cur;
  END rechercher;

END PKG_CHAMBRE;
/

SHOW ERRORS PACKAGE PKG_CHAMBRE
SHOW ERRORS PACKAGE BODY PKG_CHAMBRE

-- =====================================================================
-- JEUX D'ESSAI (a lancer un par un apres compilation, en decommentant)
-- =====================================================================
/*
SET SERVEROUTPUT ON;

-- 1. Ajout d'une chambre valide (chef), puis d'un doublon (doit echouer : ORA-20102)
EXEC PKG_CHAMBRE.ajouter('sgharbi', '306', 'DOUBLE', 2, 'FACE_MER', 260);
EXEC PKG_CHAMBRE.ajouter('sgharbi', '306', 'DOUBLE', 2, 'FACE_MER', 260);

-- 2. Modification partielle (seul le prix change)
EXEC PKG_CHAMBRE.modifier('sgharbi', '306', p_prix => 275);

-- 3. Capacite trop faible pour une reservation confirmee (doit echouer : ORA-20111)
EXEC PKG_CHAMBRE.modifier('sgharbi', '303', p_capacite => 3);

-- 4. Suppression d'une chambre avec reservation a venir (doit echouer : ORA-20107)
EXEC PKG_CHAMBRE.supprimer('sgharbi', '303');

-- 5. Suppression logique de la chambre 306 (aucune reservation)
EXEC PKG_CHAMBRE.supprimer('sgharbi', '306');

-- 6. Maintenance : chambre occupee (ORA-20112), puis chambre libre
EXEC PKG_CHAMBRE.declarer_maintenance('sgharbi', '102');
EXEC PKG_CHAMBRE.declarer_maintenance('sgharbi', '305');
EXEC PKG_CHAMBRE.fin_maintenance('sgharbi', '305');

-- 7. Disponibilite : 304 est reservee du 18 au 21/12/2026
SELECT PKG_CHAMBRE.est_disponible('sgharbi', '304', DATE '2026-12-19', DATE '2026-12-20') AS dispo_occupee,
       PKG_CHAMBRE.est_disponible('sgharbi', '304', DATE '2026-12-21', DATE '2026-12-23') AS dispo_libre
FROM DUAL;

-- 8. Recherche : chambres face mer, 2 personnes minimum, avec balcon,
--    libres du 10 au 12/12/2026
VAR rc REFCURSOR
EXEC :rc := PKG_CHAMBRE.rechercher('sgharbi', p_position => 'FACE_MER', p_capacite_min => 2, p_equipement => 'balcon', p_debut => DATE '2026-12-10', p_fin => DATE '2026-12-12');
PRINT rc

-- 9. Controle des droits (matrice Gestion des Chambres) :
--    une receptionniste ne peut pas modifier une chambre (doit echouer : ORA-20114)
EXEC PKG_CHAMBRE.modifier('wjlassi', '306', p_prix => 300);
--    mais elle peut consulter ; une femme de chambre aussi
EXEC :rc := PKG_CHAMBRE.rechercher('wjlassi', p_type => 'DOUBLE');
EXEC :rc := PKG_CHAMBRE.rechercher('fbenyoussef', p_statut => 'DISPONIBLE');
*/