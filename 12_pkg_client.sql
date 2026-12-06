-- =====================================================================
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 12 : package PKG_CLIENT (cas d'utilisation : Gestion des Clients)
-- Prerequis : script 06 (PKG_MESSAGES avec codes 204xx) execute.
-- A executer avec la connexion HOTEL (F5). Rejouable (CREATE OR REPLACE).
-- ---------------------------------------------------------------------
-- Choix de conception :
--  * Droits : CHEF RECEPTIONNISTE uniquement (cf. matrice de l'enonce).
--    L'ADMINISTRATEUR peut consulter (lecture seule).
--  * Un client est PHYSIQUE ou MORALE. Pour un client MORALE, le prenom
--    est NULL ; pour un client PHYSIQUE, le prenom est obligatoire.
--  * Verification stricte du telephone (format tunisien) et de l'email
--    via les regex deja presentes dans les contraintes de la table.
--  * Suppression = suppression logique (on ajoute une colonne ACTIF).
--  * Les controles de doublons (nom+prenom, email unique, tel unique) sont
--    faits explicitement dans le package pour des messages d'erreur clairs.
-- =====================================================================
SET DEFINE OFF;

-- ---------------------------------------------------------------------
-- 1. Ajout de la colonne ACTIF pour la suppression logique
--    (execute une seule fois ; ignorer ORA-01430 si deja fait)
-- ---------------------------------------------------------------------
BEGIN
  EXECUTE IMMEDIATE 'ALTER TABLE CLIENT ADD ACTIF CHAR(1) DEFAULT ''O'' NOT NULL';
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE = -1430 THEN NULL;  -- colonne deja existante
    ELSE RAISE;
    END IF;
END;
/

BEGIN
  EXECUTE IMMEDIATE 'ALTER TABLE CLIENT ADD CONSTRAINT CK_CLIENT_ACTIF CHECK (ACTIF IN (''O'', ''N''))';
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE = -2264 THEN NULL;  -- contrainte deja existante
    ELSE RAISE;
    END IF;
END;
/

-- ---------------------------------------------------------------------
-- 2. SPEC du package PKG_CLIENT
-- ---------------------------------------------------------------------
CREATE OR REPLACE PACKAGE PKG_CLIENT AS

  -- Ajouter un client (physique ou morale). Retourne son identifiant.
  PROCEDURE ajouter(p_login      IN  VARCHAR2,
                    p_type       IN  VARCHAR2,
                    p_nom        IN  VARCHAR2,
                    p_prenom     IN  VARCHAR2 DEFAULT NULL,
                    p_tel        IN  VARCHAR2 DEFAULT NULL,
                    p_email      IN  VARCHAR2 DEFAULT NULL,
                    p_idclt      OUT NUMBER);

  -- Modifier un client : un parametre NULL signifie "inchange"
  PROCEDURE modifier(p_login  IN VARCHAR2,
                     p_idclt  IN NUMBER,
                     p_type   IN VARCHAR2 DEFAULT NULL,
                     p_nom    IN VARCHAR2 DEFAULT NULL,
                     p_prenom IN VARCHAR2 DEFAULT NULL,
                     p_tel    IN VARCHAR2 DEFAULT NULL,
                     p_email  IN VARCHAR2 DEFAULT NULL);

  -- Suppression logique (ACTIF = 'N')
  PROCEDURE supprimer(p_login IN VARCHAR2, p_idclt IN NUMBER);

  -- Rechercher des clients (tous les criteres sont facultatifs)
  FUNCTION rechercher(p_login       IN VARCHAR2,
                      p_idclt       IN NUMBER   DEFAULT NULL,
                      p_nom         IN VARCHAR2 DEFAULT NULL,
                      p_type        IN VARCHAR2 DEFAULT NULL,
                      p_tel         IN VARCHAR2 DEFAULT NULL,
                      p_email       IN VARCHAR2 DEFAULT NULL,
                      p_avec_inactifs IN VARCHAR2 DEFAULT 'N') RETURN SYS_REFCURSOR;

  -- Lire un client par son identifiant (leve E_CLIENT_INEXISTANT sinon)
  FUNCTION lire(p_idclt IN NUMBER) RETURN CLIENT%ROWTYPE;

END PKG_CLIENT;
/

-- ---------------------------------------------------------------------
-- 3. BODY du package PKG_CLIENT
-- ---------------------------------------------------------------------
CREATE OR REPLACE PACKAGE BODY PKG_CLIENT AS

  -- Regex partagees (identiques aux contraintes CHECK de la table)
  c_tel_regex   CONSTANT VARCHAR2(60) := '^(\+216 ?)?[2-579][0-9]{7}$';
  c_email_regex CONSTANT VARCHAR2(100) := '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$';

  -- -------------------------------------------------------------------
  -- Fonctions et procedures privees
  -- -------------------------------------------------------------------

  -- Verifie que l'utilisateur est CHEF RECEPTIONNISTE ou ADMINISTRATEUR
  PROCEDURE verifier_acces(p_login IN VARCHAR2,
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

    IF p_ecriture THEN
      -- Ecriture : CHEF RECEPTIONNISTE uniquement
      IF v_role <> 'CHEF RECEPTIONNISTE' THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_CHEF_SEULEMENT);
      END IF;
    ELSE
      -- Lecture : CHEF ou ADMIN
      IF v_role NOT IN ('CHEF RECEPTIONNISTE', 'ADMINISTRATEUR') THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_ROLE_NON_AUTORISE);
      END IF;
    END IF;
  END verifier_acces;

  -- Valide les champs d'un client (nom, type, prenom, tel, email)
  PROCEDURE valider_champs(p_type   IN VARCHAR2,
                           p_nom    IN VARCHAR2,
                           p_prenom IN VARCHAR2,
                           p_tel    IN VARCHAR2,
                           p_email  IN VARCHAR2) IS
  BEGIN
    IF p_nom IS NULL OR TRIM(p_nom) IS NULL THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_NOM_VIDE);
    END IF;

    IF p_type IS NULL OR UPPER(TRIM(p_type)) NOT IN ('PHYSIQUE', 'MORALE') THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_TYPE_INVALIDE, p_type);
    END IF;

    IF UPPER(TRIM(p_type)) = 'PHYSIQUE' AND (p_prenom IS NULL OR TRIM(p_prenom) IS NULL) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_PRENOM_OBLIGATOIRE);
    END IF;

    IF p_tel IS NOT NULL AND NOT REGEXP_LIKE(TRIM(p_tel), c_tel_regex) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_TEL_INVALIDE, p_tel);
    END IF;

    IF p_email IS NOT NULL AND NOT REGEXP_LIKE(TRIM(p_email), c_email_regex) THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_EMAIL_INVALIDE, p_email);
    END IF;
  END valider_champs;

  -- Verifie l'identite (nom + prenom), le telephone et l'email.
  -- p_exclu permet d'ignorer le client en cours de modification.
  PROCEDURE verifier_unicite(p_nom    IN VARCHAR2,
                             p_prenom IN VARCHAR2,
                             p_tel    IN VARCHAR2,
                             p_email  IN VARCHAR2,
                             p_exclu  IN NUMBER DEFAULT NULL) IS
    v_nb NUMBER;
  BEGIN
    -- Doublon d'identite : meme nom et meme prenom (casse ignoree)
    SELECT COUNT(*) INTO v_nb
      FROM CLIENT
     WHERE UPPER(TRIM(NomClt)) = UPPER(TRIM(p_nom))
       AND NVL(UPPER(TRIM(PrenomClt)), '~') = NVL(UPPER(TRIM(p_prenom)), '~')
       AND IdClt <> NVL(p_exclu, -1)
       AND ACTIF = 'O';
    IF v_nb > 0 THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_IDENTITE_EXISTE,
                         TRIM(p_nom) || ' ' || NVL(TRIM(p_prenom), ''));
    END IF;

    IF p_tel IS NOT NULL THEN
      SELECT COUNT(*) INTO v_nb
        FROM CLIENT
       WHERE TelClt = TRIM(p_tel)
         AND IdClt <> NVL(p_exclu, -1);
      IF v_nb > 0 THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_TEL_DEJA_UTILISE, p_tel);
      END IF;
    END IF;

    IF p_email IS NOT NULL THEN
      SELECT COUNT(*) INTO v_nb
        FROM CLIENT
       WHERE LOWER(EmailClt) = LOWER(TRIM(p_email))
         AND IdClt <> NVL(p_exclu, -1);
      IF v_nb > 0 THEN
        PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_EMAIL_DEJA_UTILISE, p_email);
      END IF;
    END IF;
  END verifier_unicite;

  -- -------------------------------------------------------------------
  -- Fonction publique : lire un client
  -- -------------------------------------------------------------------
  FUNCTION lire(p_idclt IN NUMBER) RETURN CLIENT%ROWTYPE IS
    v_c CLIENT%ROWTYPE;
  BEGIN
    SELECT * INTO v_c FROM CLIENT WHERE IdClt = p_idclt;
    RETURN v_c;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_INEXISTANT, TO_CHAR(p_idclt));
      RETURN v_c;
  END lire;

  -- -------------------------------------------------------------------
  -- Procedure : ajouter un client
  -- -------------------------------------------------------------------
  PROCEDURE ajouter(p_login      IN  VARCHAR2,
                    p_type       IN  VARCHAR2,
                    p_nom        IN  VARCHAR2,
                    p_prenom     IN  VARCHAR2 DEFAULT NULL,
                    p_tel        IN  VARCHAR2 DEFAULT NULL,
                    p_email      IN  VARCHAR2 DEFAULT NULL,
                    p_idclt      OUT NUMBER) IS
    v_type  VARCHAR2(10) := UPPER(TRIM(p_type));
    v_nom   VARCHAR2(100) := TRIM(p_nom);
    v_prenom VARCHAR2(50);
    v_tel   VARCHAR2(20);
    v_email VARCHAR2(100);
    v_id    NUMBER;
  BEGIN
    verifier_acces(p_login, p_ecriture => TRUE);

    -- Normalisation
    IF v_type = 'PHYSIQUE' THEN
      v_prenom := TRIM(p_prenom);
    ELSE
      v_prenom := NULL;  -- une personne morale n'a pas de prenom
    END IF;
    IF p_tel IS NOT NULL THEN
      v_tel := TRIM(p_tel);
    END IF;
    IF p_email IS NOT NULL THEN
      v_email := LOWER(TRIM(p_email));
    END IF;

    valider_champs(v_type, v_nom, v_prenom, v_tel, v_email);
    verifier_unicite(v_nom, v_prenom, v_tel, v_email);

    SELECT SEQ_CLIENT.NEXTVAL INTO v_id FROM DUAL;
    INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
    VALUES (v_id, v_type, v_nom, v_prenom, v_tel, v_email);

    p_idclt := v_id;
    COMMIT;
    PKG_MESSAGES.info('Client cree : ' || v_id || ' (' || v_nom || ')');
  END ajouter;

  -- -------------------------------------------------------------------
  -- Procedure : modifier un client
  -- -------------------------------------------------------------------
  PROCEDURE modifier(p_login  IN VARCHAR2,
                     p_idclt  IN NUMBER,
                     p_type   IN VARCHAR2 DEFAULT NULL,
                     p_nom    IN VARCHAR2 DEFAULT NULL,
                     p_prenom IN VARCHAR2 DEFAULT NULL,
                     p_tel    IN VARCHAR2 DEFAULT NULL,
                     p_email  IN VARCHAR2 DEFAULT NULL) IS
    v_c      CLIENT%ROWTYPE;
    v_type   VARCHAR2(10);
    v_nom    VARCHAR2(100);
    v_prenom VARCHAR2(50);
    v_tel    VARCHAR2(20);
    v_email  VARCHAR2(100);
  BEGIN
    verifier_acces(p_login, p_ecriture => TRUE);

    -- On lit le client existant (leve E_CLIENT_INEXISTANT si absent)
    SELECT * INTO v_c FROM CLIENT WHERE IdClt = p_idclt;

    -- Si le client est desactive, on refuse la modification
    IF v_c.ACTIF = 'N' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_DEJA_INACTIF, TO_CHAR(p_idclt));
    END IF;

    -- Fusion : NULL = inchangé
    v_type   := NVL(UPPER(TRIM(p_type)), v_c.TypeClt);
    v_nom    := NVL(TRIM(p_nom),         v_c.NomClt);
    v_tel    := NVL(TRIM(p_tel),         v_c.TelClt);
    v_email  := NVL(LOWER(TRIM(p_email)),v_c.EmailClt);

    -- Gestion du prenom selon le type
    IF v_type = 'PHYSIQUE' THEN
      v_prenom := NVL(TRIM(p_prenom), v_c.PrenomClt);
    ELSE
      v_prenom := NULL;
    END IF;

    valider_champs(v_type, v_nom, v_prenom, v_tel, v_email);
    verifier_unicite(v_nom, v_prenom, v_tel, v_email, p_idclt);

    UPDATE CLIENT
       SET TypeClt    = v_type,
           NomClt     = v_nom,
           PrenomClt  = v_prenom,
           TelClt     = v_tel,
           EmailClt   = v_email
     WHERE IdClt = p_idclt;

    COMMIT;
    PKG_MESSAGES.info('Client ' || p_idclt || ' modifie.');
  END modifier;

  -- -------------------------------------------------------------------
  -- Procedure : supprimer logiquement un client
  -- -------------------------------------------------------------------
  PROCEDURE supprimer(p_login IN VARCHAR2, p_idclt IN NUMBER) IS
    v_c  CLIENT%ROWTYPE;
    v_nb NUMBER;
  BEGIN
    verifier_acces(p_login, p_ecriture => TRUE);

    SELECT * INTO v_c FROM CLIENT WHERE IdClt = p_idclt;

    IF v_c.ACTIF = 'N' THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_DEJA_INACTIF, TO_CHAR(p_idclt));
    END IF;

    -- Refus si le client a des reservations CONFIRMEE en cours ou a venir
    SELECT COUNT(*) INTO v_nb
      FROM RESERVATION
     WHERE IdClt = p_idclt
       AND STATUT = 'CONFIRMEE'
       AND ACTIF = 'O'
       AND DATE_DEPART >= TRUNC(SYSDATE);

    IF v_nb > 0 THEN
      PKG_MESSAGES.lever(PKG_MESSAGES.E_CLIENT_SUPPR_IMPOSS, TO_CHAR(p_idclt));
    END IF;

    UPDATE CLIENT SET ACTIF = 'N' WHERE IdClt = p_idclt;
    COMMIT;
    PKG_MESSAGES.info('Client ' || p_idclt || ' desactive (suppression logique).');
  END supprimer;

  -- -------------------------------------------------------------------
  -- Fonction : rechercher des clients
  -- -------------------------------------------------------------------
  FUNCTION rechercher(p_login         IN VARCHAR2,
                      p_idclt         IN NUMBER   DEFAULT NULL,
                      p_nom           IN VARCHAR2 DEFAULT NULL,
                      p_type          IN VARCHAR2 DEFAULT NULL,
                      p_tel           IN VARCHAR2 DEFAULT NULL,
                      p_email         IN VARCHAR2 DEFAULT NULL,
                      p_avec_inactifs IN VARCHAR2 DEFAULT 'N') RETURN SYS_REFCURSOR IS
    v_cur SYS_REFCURSOR;
  BEGIN
    verifier_acces(p_login, p_ecriture => FALSE);

    OPEN v_cur FOR
      SELECT c.IdClt,
             c.TypeClt,
             c.NomClt,
             c.PrenomClt,
             c.TelClt,
             c.EmailClt,
             c.ACTIF
        FROM CLIENT c
       WHERE (p_idclt IS NULL   OR c.IdClt = p_idclt)
         AND (p_nom IS NULL     OR UPPER(c.NomClt) LIKE '%' || UPPER(TRIM(p_nom)) || '%'
                                 OR UPPER(c.PrenomClt) LIKE '%' || UPPER(TRIM(p_nom)) || '%')
         AND (p_type IS NULL    OR c.TypeClt = UPPER(TRIM(p_type)))
         AND (p_tel IS NULL     OR c.TelClt = TRIM(p_tel))
         AND (p_email IS NULL   OR LOWER(c.EmailClt) = LOWER(TRIM(p_email)))
         AND (NVL(UPPER(p_avec_inactifs), 'N') = 'O' OR c.ACTIF = 'O')
       ORDER BY c.NomClt, c.PrenomClt, c.IdClt;

    RETURN v_cur;
  END rechercher;

END PKG_CLIENT;
/

SHOW ERRORS PACKAGE PKG_CLIENT
SHOW ERRORS PACKAGE BODY PKG_CLIENT

-- =====================================================================
-- JEUX D'ESSAI (a lancer un par un, en decommentant)
-- Logins : sgharbi (chef), mtrabelsi (admin), wjlassi (receptionniste).
-- =====================================================================
/*
SET SERVEROUTPUT ON;

-- 1. Ajout d'un client PHYSIQUE valide
DECLARE
  v_id NUMBER;
BEGIN
  PKG_CLIENT.ajouter('sgharbi', 'PHYSIQUE', 'Trabelsi', 'Sami',
                     '55112233', 'sami.trabelsi@mail.tn', v_id);
  DBMS_OUTPUT.PUT_LINE('Client cree : ' || v_id);
END;
/

-- 2. Ajout d'un client MORALE valide (prenom NULL ignore)
DECLARE
  v_id NUMBER;
BEGIN
  PKG_CLIENT.ajouter('sgharbi', 'MORALE', 'TechnoSoft SARL', NULL,
                     '71234567', 'contact@technosoft.tn', v_id);
  DBMS_OUTPUT.PUT_LINE('Client morale cree : ' || v_id);
END;
/

-- 3. Telephone invalide (ORA-20404)
DECLARE
  v_id NUMBER;
BEGIN
  PKG_CLIENT.ajouter('sgharbi', 'PHYSIQUE', 'Test', 'Test',
                     '12345', 'test@mail.tn', v_id);
END;
/

-- 4. Email invalide (ORA-20405)
DECLARE
  v_id NUMBER;
BEGIN
  PKG_CLIENT.ajouter('sgharbi', 'PHYSIQUE', 'Test', 'Test',
                     '55112233', 'pas-un-email', v_id);
END;
/

-- 5. Prenom manquant pour un PHYSIQUE (ORA-20403)
DECLARE
  v_id NUMBER;
BEGIN
  PKG_CLIENT.ajouter('sgharbi', 'PHYSIQUE', 'Test', NULL,
                     '55112244', 'test2@mail.tn', v_id);
END;
/

-- 6. Email deja utilise (ORA-20407)
DECLARE
  v_id NUMBER;
BEGIN
  PKG_CLIENT.ajouter('sgharbi', 'PHYSIQUE', 'Autre', 'Personne',
                     '55112255', 'sami.trabelsi@mail.tn', v_id);
END;
/

-- 6b. Nom + prenom deja utilises (ORA-20410)
DECLARE
  v_id NUMBER;
BEGIN
  PKG_CLIENT.ajouter('sgharbi', 'PHYSIQUE', 'Ben Ammar', 'Karim',
                     '55223344', 'karim.benammar2@mail.tn', v_id);
END;
/

-- 7. Role non autorise : un receptionniste ne peut pas ajouter (ORA-20210)
DECLARE
  v_id NUMBER;
BEGIN
  PKG_CLIENT.ajouter('wjlassi', 'PHYSIQUE', 'Test', 'Test',
                     '55112266', 'test3@mail.tn', v_id);
END;
/

-- 8. Modification partielle (seul le telephone change)
DECLARE
  v_id NUMBER;
BEGIN
  SELECT IdClt INTO v_id FROM CLIENT WHERE EmailClt = 'sami.trabelsi@mail.tn';
  PKG_CLIENT.modifier('sgharbi', v_id, p_tel => '55998877');
END;
/

-- 9. Recherche par nom
VAR rc REFCURSOR
EXEC :rc := PKG_CLIENT.rechercher('sgharbi', p_nom => 'trabelsi');
PRINT rc

-- 10. Suppression logique d'un client sans reservation en cours
DECLARE
  v_id NUMBER;
BEGIN
  SELECT IdClt INTO v_id FROM CLIENT WHERE EmailClt = 'contact@technosoft.tn';
  PKG_CLIENT.supprimer('sgharbi', v_id);
END;
/

-- 11. Suppression impossible : le client a une reservation confirmee (ORA-20408)
DECLARE
  v_id NUMBER;
BEGIN
  SELECT IdClt INTO v_id FROM CLIENT WHERE NomClt = 'Ben Ammar' AND ROWNUM = 1;
  PKG_CLIENT.supprimer('sgharbi', v_id);
END;
/

-- 12. Verification finale
SELECT IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt, ACTIF
FROM CLIENT
ORDER BY IdClt;
*/