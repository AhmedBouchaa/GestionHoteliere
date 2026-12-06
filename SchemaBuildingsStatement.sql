-- =====================================================================
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 01 : tables, sequences, index (Oracle)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. SEQUENCES
-- ---------------------------------------------------------------------
CREATE SEQUENCE SEQ_CLIENT       START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE SEQ_EMPLOYE      START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE SEQ_UTILISATEUR  START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE SEQ_RESERVATION  START WITH 1000 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE SEQ_MVT_RESERV   START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE SEQ_EQUIPEMENT   START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE SEQ_ALERTES      START WITH 1 INCREMENT BY 1 NOCACHE;

-- ---------------------------------------------------------------------
-- 2. TABLE CLIENT
-- Nom = personne physique ou morale -> prenom obligatoire seulement
-- pour une personne physique.
-- Doublons : email unique et telephone unique (controle complementaire
-- dans le package a l'insertion).
-- ---------------------------------------------------------------------
CREATE TABLE CLIENT (
    IdClt      NUMBER,
    TypeClt    VARCHAR2(10) DEFAULT 'PHYSIQUE' NOT NULL,
    NomClt     VARCHAR2(100) NOT NULL,
    PrenomClt  VARCHAR2(50),
    TelClt     VARCHAR2(20),
    EmailClt   VARCHAR2(100),
    CONSTRAINT PK_CLIENT PRIMARY KEY (IdClt),
    CONSTRAINT CK_CLIENT_TYPE CHECK (TypeClt IN ('PHYSIQUE', 'MORALE')),
    CONSTRAINT CK_CLIENT_PRENOM
        CHECK (TypeClt = 'MORALE' OR PrenomClt IS NOT NULL),
    CONSTRAINT CK_CLIENT_TEL
        CHECK (TelClt IS NULL OR REGEXP_LIKE(TelClt, '^(\+216 ?)?[2-579][0-9]{7}$')),
    CONSTRAINT CK_CLIENT_EMAIL
        CHECK (EmailClt IS NULL OR REGEXP_LIKE(EmailClt,
               '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')),
    CONSTRAINT UQ_CLIENT_EMAIL UNIQUE (EmailClt),
    CONSTRAINT UQ_CLIENT_TEL   UNIQUE (TelClt)
);

-- ---------------------------------------------------------------------
-- 3. TABLE CHAMBRE (capacite + position par rapport a la mer)
-- ---------------------------------------------------------------------
CREATE TABLE CHAMBRE (
    NumChambre   VARCHAR2(10) NOT NULL,
    TypeChambre  VARCHAR2(30) NOT NULL,
    CAPACITE     NUMBER(2) NOT NULL,
    POSITION_MER VARCHAR2(20) NOT NULL,
    PRIX_NUIT    NUMBER(10,2) NOT NULL,
    STATUT       VARCHAR2(20) DEFAULT 'DISPONIBLE' NOT NULL,
    CONSTRAINT PK_CHAMBRE PRIMARY KEY (NumChambre),
    CONSTRAINT CK_CHAMBRE_CAPACITE CHECK (CAPACITE >= 1),
    CONSTRAINT CK_CHAMBRE_POSITION
        CHECK (POSITION_MER IN ('FACE_MER', 'VUE_PARTIELLE', 'SANS_VUE')),
    CONSTRAINT CK_CHAMBRE_PRIX CHECK (PRIX_NUIT >= 0),
    CONSTRAINT CK_CHAMBRE_STATUT
        CHECK (STATUT IN ('DISPONIBLE', 'OCCUPEE', 'MAINTENANCE'))
);

-- ---------------------------------------------------------------------
-- 4. EQUIPEMENTS (une chambre peut avoir plusieurs equipements)
-- ---------------------------------------------------------------------
CREATE TABLE EQUIPEMENT (
    IdEquip      NUMBER,
    LibelleEquip VARCHAR2(60) NOT NULL,
    CONSTRAINT PK_EQUIPEMENT PRIMARY KEY (IdEquip),
    CONSTRAINT UQ_EQUIPEMENT_LIB UNIQUE (LibelleEquip)
);

CREATE TABLE CHAMBRE_EQUIPEMENT (
    NumChambre VARCHAR2(10) NOT NULL,
    IdEquip    NUMBER NOT NULL,
    CONSTRAINT PK_CHAMBRE_EQUIP PRIMARY KEY (NumChambre, IdEquip),
    CONSTRAINT FK_CE_CHAMBRE FOREIGN KEY (NumChambre) REFERENCES CHAMBRE(NumChambre),
    CONSTRAINT FK_CE_EQUIP   FOREIGN KEY (IdEquip)    REFERENCES EQUIPEMENT(IdEquip)
);

-- ---------------------------------------------------------------------
-- 5. TABLE EMPLOYE (creee AVANT UTILISATEUR)
-- ---------------------------------------------------------------------
CREATE TABLE EMPLOYE (
    IdEmploye     NUMBER,
    NomEmp        VARCHAR2(50) NOT NULL,
    PrenomEmp     VARCHAR2(50) NOT NULL,
    TelEmp        VARCHAR2(20),
    EmailEmp      VARCHAR2(100),
    POSTE         VARCHAR2(50) NOT NULL,
    DATE_EMBAUCHE DATE DEFAULT SYSDATE,
    SALAIRE       NUMBER(10,2),
    STATUT        VARCHAR2(20) DEFAULT 'ACTIF' NOT NULL,
    CONSTRAINT PK_EMPLOYE PRIMARY KEY (IdEmploye),
    CONSTRAINT UQ_EMPLOYE_EMAIL UNIQUE (EmailEmp),
    CONSTRAINT CK_EMPLOYE_SALAIRE CHECK (SALAIRE IS NULL OR SALAIRE >= 0),
    CONSTRAINT CK_EMPLOYE_STATUT CHECK (STATUT IN ('ACTIF', 'INACTIF')),
    CONSTRAINT CK_EMPLOYE_TEL
        CHECK (TelEmp IS NULL OR REGEXP_LIKE(TelEmp, '^(\+216 ?)?[2-579][0-9]{7}$')),
    CONSTRAINT CK_EMPLOYE_EMAIL
        CHECK (EmailEmp IS NULL OR REGEXP_LIKE(EmailEmp,
               '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'))
);

-- ---------------------------------------------------------------------
-- 6. TABLE UTILISATEUR (login et mot de passe obligatoires)
-- Le mot de passe doit etre stocke sous forme de hash, jamais en clair.
-- ---------------------------------------------------------------------
CREATE TABLE UTILISATEUR (
    IdUtilisateur NUMBER,
    IdEmploye     NUMBER NOT NULL,
    Login         VARCHAR2(20) NOT NULL,
    MOT_DE_PASSE  VARCHAR2(255) NOT NULL,
    ROLE          VARCHAR2(20) DEFAULT 'RECEPTIONNISTE' NOT NULL,
    CONSTRAINT PK_UTILISATEUR PRIMARY KEY (IdUtilisateur),
    CONSTRAINT UQ_UTILISATEUR_LOGIN UNIQUE (Login),
    CONSTRAINT UQ_UTILISATEUR_EMP UNIQUE (IdEmploye),
    CONSTRAINT FK_UTILISATEUR_EMPLOYE FOREIGN KEY (IdEmploye)
        REFERENCES EMPLOYE(IdEmploye),
    CONSTRAINT CK_UTILISATEUR_ROLE
        CHECK (ROLE IN ('ADMINISTRATEUR', 'RECEPTIONNISTE',
                        'CHEF RECEPTIONNISTE', 'FEMME DE CHAMBRE'))
);

-- ---------------------------------------------------------------------
-- 7. TABLE RESERVATION
-- Statuts de l'enonce : CONFIRMEE -> TERMINEE ou CONFIRMEE -> ANNULEE
-- MONTANT_RESERV = acompte (frais de reservation)
-- ---------------------------------------------------------------------
CREATE TABLE RESERVATION (
    NumReserv        NUMBER,
    IdClt            NUMBER NOT NULL,
    NumChambre       VARCHAR2(10) NOT NULL,
    NbrPersonne      NUMBER(2) NOT NULL,
    DATE_ARRIVEE     DATE NOT NULL,
    DATE_DEPART      DATE NOT NULL,
    DATE_RESERVATION DATE DEFAULT SYSDATE NOT NULL,
    STATUT           VARCHAR2(20) DEFAULT 'CONFIRMEE' NOT NULL,
    MONTANT_TOTAL    NUMBER(10,2) NOT NULL,
    MONTANT_RESERV   NUMBER(10,2) NOT NULL,
    ACTIF            CHAR(1) DEFAULT 'O' NOT NULL,
    CONSTRAINT PK_RESERVATION PRIMARY KEY (NumReserv),
    CONSTRAINT FK_RES_CLIENT  FOREIGN KEY (IdClt) REFERENCES CLIENT(IdClt),
    CONSTRAINT FK_RES_CHAMBRE FOREIGN KEY (NumChambre) REFERENCES CHAMBRE(NumChambre),
    CONSTRAINT CK_RES_DATES CHECK (DATE_DEPART > DATE_ARRIVEE),
    CONSTRAINT CK_RES_NBR CHECK (NbrPersonne >= 1),
    CONSTRAINT CK_RES_STATUT CHECK (STATUT IN ('CONFIRMEE', 'ANNULEE', 'TERMINEE')),
    CONSTRAINT CK_RES_MONTANT CHECK (MONTANT_TOTAL >= 0),
    CONSTRAINT CK_RES_ACOMPTE CHECK (MONTANT_RESERV >= 0 AND MONTANT_RESERV <= MONTANT_TOTAL),
    CONSTRAINT CK_RES_ACTIF CHECK (ACTIF IN ('O', 'N'))
);

-- ---------------------------------------------------------------------
-- 8. HISTORIQUE DES RESERVATIONS (Mouvements_Reservation)
-- ---------------------------------------------------------------------
CREATE TABLE MOUVEMENTS_RESERVATION (
    IdMvt          NUMBER,
    DATE_MVT       DATE DEFAULT SYSDATE NOT NULL,
    TypeMvt        VARCHAR2(20) NOT NULL,
    NumReserv      NUMBER NOT NULL,
    IdClt          NUMBER NOT NULL,
    MONTANT_RESERV NUMBER(10,2),
    DATE_DEB       DATE,
    DATE_FIN       DATE,
    CONSTRAINT PK_MVT_RESERV PRIMARY KEY (IdMvt),
    CONSTRAINT FK_MVT_RESERV FOREIGN KEY (NumReserv) REFERENCES RESERVATION(NumReserv),
    CONSTRAINT FK_MVT_CLIENT FOREIGN KEY (IdClt) REFERENCES CLIENT(IdClt),
    CONSTRAINT CK_MVT_TYPE CHECK (TypeMvt IN ('CREATION', 'MODIFICATION', 'ANNULATION'))
);

-- ---------------------------------------------------------------------
-- 9. TABLE NETTOYAGE
-- Une ligne par (chambre, jour). NOMBRE_NETTOYAGES compte les passages
-- du jour ; au-dela de 1, l'observation (la raison) est obligatoire.
-- DEMI_JOURNEE sert a la regle des 5 chambres max par employe.
-- ---------------------------------------------------------------------
CREATE TABLE NETTOYAGE (
    NumChambre        VARCHAR2(10) NOT NULL,
    DATE_NETTOYAGE    DATE NOT NULL,
    IdEmploye         NUMBER NOT NULL,
    DEMI_JOURNEE      VARCHAR2(12) NOT NULL,
    NOMBRE_NETTOYAGES NUMBER DEFAULT 1 NOT NULL,
    OBSERVATION       VARCHAR2(255),
    EtatNet           VARCHAR2(20) DEFAULT 'PROGRAMMER' NOT NULL,
    CONSTRAINT PK_NETTOYAGE PRIMARY KEY (NumChambre, DATE_NETTOYAGE),
    CONSTRAINT FK_NETTOYAGE_CHAMBRE FOREIGN KEY (NumChambre) REFERENCES CHAMBRE(NumChambre),
    CONSTRAINT FK_NETTOYAGE_EMPLOYE FOREIGN KEY (IdEmploye) REFERENCES EMPLOYE(IdEmploye),
    CONSTRAINT CK_NETTOYAGE_JOUR CHECK (DATE_NETTOYAGE = TRUNC(DATE_NETTOYAGE)),
    CONSTRAINT CK_NETTOYAGE_DEMI CHECK (DEMI_JOURNEE IN ('MATIN', 'APRES_MIDI')),
    CONSTRAINT CK_NETTOYAGE_NB CHECK (NOMBRE_NETTOYAGES >= 1),
    CONSTRAINT CK_NETTOYAGE_OBS
        CHECK (NOMBRE_NETTOYAGES = 1 OR OBSERVATION IS NOT NULL),
    CONSTRAINT CK_NETTOYAGE_ETAT
        CHECK (EtatNet IN ('PROGRAMMER', 'ENCOURS', 'TERMINER', 'ANNULE'))
);

-- ---------------------------------------------------------------------
-- 9bis. JOURNAL DES ALERTES (alimente par le trigger LDD du script 08)
-- ---------------------------------------------------------------------
CREATE TABLE JOURNAL_ALERTES (
    IdAlerte       NUMBER,
    DATE_ALERTE    DATE DEFAULT SYSDATE NOT NULL,
    TYPE_EVENEMENT VARCHAR2(30) NOT NULL,
    TYPE_OBJET     VARCHAR2(30),
    NOM_OBJET      VARCHAR2(128),
    UTILISATEUR    VARCHAR2(30),
    DETAILS        VARCHAR2(4000),
    CONSTRAINT PK_JOURNAL_ALERTES PRIMARY KEY (IdAlerte)
);

-- ---------------------------------------------------------------------
-- 10. INDEX (en plus des index crees par PK et UNIQUE)
-- ---------------------------------------------------------------------
-- Cles etrangeres (jointures et verifications d'integrite)
CREATE INDEX IDX_RES_CLIENT       ON RESERVATION (IdClt);
CREATE INDEX IDX_MVT_RESERV       ON MOUVEMENTS_RESERVATION (NumReserv);
CREATE INDEX IDX_NETTOYAGE_EMP    ON NETTOYAGE (IdEmploye, DATE_NETTOYAGE);
CREATE INDEX IDX_CE_EQUIP         ON CHAMBRE_EQUIPEMENT (IdEquip);

-- Verification de disponibilite d'une chambre sur une periode
CREATE INDEX IDX_RES_DISPO ON RESERVATION (NumChambre, DATE_ARRIVEE, DATE_DEPART);

-- Recherche par date / statut (annulation auto, rappels)
CREATE INDEX IDX_RES_ARRIVEE_STATUT ON RESERVATION (DATE_ARRIVEE, STATUT);

-- Recherche de clients par nom
CREATE INDEX IDX_CLIENT_NOM ON CLIENT (UPPER(NomClt));

-- Recherche de chambres disponibles
CREATE INDEX IDX_CHAMBRE_STATUT ON CHAMBRE (STATUT, TypeChambre);

-- Consultation des nettoyages par etat
CREATE INDEX IDX_NETTOYAGE_ETAT ON NETTOYAGE (EtatNet, DATE_NETTOYAGE);


-- =====================================================================
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 02 : suppression logique des chambres + donnees
--             (EQUIPEMENT, CHAMBRE, CHAMBRE_EQUIPEMENT)
-- A executer avec la connexion HOTEL, en mode script (F5).
-- ---------------------------------------------------------------------
-- Note : les chambres 102, 203 et 301 sont OCCUPEE et la chambre 205 est
-- en MAINTENANCE. Les reservations des scripts suivants devront rester
-- coherentes avec ces statuts.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Suppression logique des chambres
-- ---------------------------------------------------------------------
ALTER TABLE CHAMBRE ADD ACTIF CHAR(1) DEFAULT 'O' NOT NULL;
ALTER TABLE CHAMBRE ADD CONSTRAINT CK_CHAMBRE_ACTIF CHECK (ACTIF IN ('O', 'N'));

-- =====================================================================
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 06 : package PKG_MESSAGES (version 3)
-- Centralise tous les messages d'erreur, d'information et de notification
-- de l'application.
-- Plages de codes :
--   20101-20199 chambres
--   20201-20299 reservations
--   20301-20399 nettoyages
--   20401-20499 clients
-- A executer avec la connexion HOTEL (F5). Rejouable (CREATE OR REPLACE).
-- =====================================================================
SET DEFINE OFF;

CREATE OR REPLACE PACKAGE PKG_MESSAGES AS

  -- Codes d'erreur : chambres
  E_CHAMBRE_INEXISTANTE    CONSTANT NUMBER := -20101;
  E_CHAMBRE_NUM_UTILISE    CONSTANT NUMBER := -20102;
  E_CHAMBRE_TYPE_INVALIDE  CONSTANT NUMBER := -20103;
  E_CHAMBRE_CAPACITE       CONSTANT NUMBER := -20104;
  E_CHAMBRE_POSITION       CONSTANT NUMBER := -20105;
  E_CHAMBRE_PRIX           CONSTANT NUMBER := -20106;
  E_CHAMBRE_SUPPR_IMPOSS   CONSTANT NUMBER := -20107;
  E_EQUIP_INEXISTANT       CONSTANT NUMBER := -20108;
  E_EQUIP_DEJA_ASSOCIE     CONSTANT NUMBER := -20109;
  E_EQUIP_NON_ASSOCIE      CONSTANT NUMBER := -20110;
  E_CAPACITE_RESERVATION   CONSTANT NUMBER := -20111;
  E_CHAMBRE_OCCUPEE        CONSTANT NUMBER := -20112;
  E_PAS_EN_MAINTENANCE     CONSTANT NUMBER := -20113;
  E_CHAMBRE_ROLE           CONSTANT NUMBER := -20114;
  E_PERIODE_INVALIDE       CONSTANT NUMBER := -20115;

  -- Codes d'erreur : reservations
  E_RESERVATION_INEXISTANTE CONSTANT NUMBER := -20201;
  E_CLIENT_INEXISTANT       CONSTANT NUMBER := -20202;
  E_AUCUNE_NUITEE           CONSTANT NUMBER := -20203;
  E_ARRIVEE_PASSEE          CONSTANT NUMBER := -20204;
  E_ACOMPTE_INVALIDE        CONSTANT NUMBER := -20205;
  E_PERSONNES_CAPACITE      CONSTANT NUMBER := -20206;
  E_CHAMBRE_INDISPONIBLE    CONSTANT NUMBER := -20207;
  E_RESERV_NON_MODIFIABLE   CONSTANT NUMBER := -20208;
  E_ROLE_NON_AUTORISE       CONSTANT NUMBER := -20209;
  E_CHEF_SEULEMENT          CONSTANT NUMBER := -20210;
  E_UTILISATEUR_INCONNU     CONSTANT NUMBER := -20211;
  E_ANNULATION_IMPOSSIBLE   CONSTANT NUMBER := -20212;
  E_RESERVATION_SUPPRIMEE   CONSTANT NUMBER := -20213;

  -- Codes d'erreur : nettoyages
  E_NETTOYAGE_INEXISTANT    CONSTANT NUMBER := -20301;
  E_EMPLOYE_NON_FEMME_CH    CONSTANT NUMBER := -20302;
  E_CHAMBRE_DEJA_AFFECTEE   CONSTANT NUMBER := -20303;
  E_SECOND_NETT_IMPOSSIBLE  CONSTANT NUMBER := -20304;
  E_RAISON_OBLIGATOIRE      CONSTANT NUMBER := -20305;
  E_MAX_CHAMBRES            CONSTANT NUMBER := -20306;
  E_DEMI_JOURNEE_INVALIDE   CONSTANT NUMBER := -20307;
  E_NETT_DATE_PASSEE        CONSTANT NUMBER := -20308;
  E_JOUR_MEME_SEULEMENT     CONSTANT NUMBER := -20309;
  E_TRANSITION_INTERDITE    CONSTANT NUMBER := -20310;
  E_NETT_ANNULE             CONSTANT NUMBER := -20311;
  E_ROLE_NETTOYAGE          CONSTANT NUMBER := -20312;
  E_ANNULATION_NETT         CONSTANT NUMBER := -20313;
  E_NETT_AUTRUI             CONSTANT NUMBER := -20314;
  E_NOMBRE_INVALIDE         CONSTANT NUMBER := -20315;

  -- Codes d'erreur : clients
  E_CLIENT_NOM_VIDE          CONSTANT NUMBER := -20401;
  E_CLIENT_TYPE_INVALIDE     CONSTANT NUMBER := -20402;
  E_CLIENT_PRENOM_OBLIGATOIRE CONSTANT NUMBER := -20403;
  E_CLIENT_TEL_INVALIDE      CONSTANT NUMBER := -20404;
  E_CLIENT_EMAIL_INVALIDE    CONSTANT NUMBER := -20405;
  E_CLIENT_TEL_DEJA_UTILISE  CONSTANT NUMBER := -20406;
  E_CLIENT_EMAIL_DEJA_UTILISE CONSTANT NUMBER := -20407;
  E_CLIENT_SUPPR_IMPOSS      CONSTANT NUMBER := -20408;
  E_CLIENT_DEJA_INACTIF      CONSTANT NUMBER := -20409;
  E_CLIENT_IDENTITE_EXISTE    CONSTANT NUMBER := -20410;

  -- Retourne le texte associe a un code d'erreur
  FUNCTION msg(p_code IN NUMBER) RETURN VARCHAR2;

  -- Leve l'erreur applicative correspondant au code (detail facultatif)
  PROCEDURE lever(p_code IN NUMBER, p_detail IN VARCHAR2 DEFAULT NULL);

  -- Affiche un message d'information (DBMS_OUTPUT)
  PROCEDURE info(p_texte IN VARCHAR2);

  -- Textes des notifications envoyees aux clients
  FUNCTION texte_confirmation(p_nom     IN VARCHAR2,
                              p_num     IN NUMBER,
                              p_chambre IN VARCHAR2,
                              p_arrivee IN DATE,
                              p_depart  IN DATE,
                              p_acompte IN NUMBER) RETURN VARCHAR2;

  FUNCTION texte_rappel(p_nom     IN VARCHAR2,
                        p_num     IN NUMBER,
                        p_chambre IN VARCHAR2,
                        p_arrivee IN DATE) RETURN VARCHAR2;

  FUNCTION texte_annulation(p_nom          IN VARCHAR2,
                            p_num          IN NUMBER,
                            p_remboursable IN NUMBER) RETURN VARCHAR2;

END PKG_MESSAGES;
/

CREATE OR REPLACE PACKAGE BODY PKG_MESSAGES AS

  FUNCTION msg(p_code IN NUMBER) RETURN VARCHAR2 IS
    v_txt VARCHAR2(300);
  BEGIN
    v_txt := CASE p_code
      -- Chambres
      WHEN -20101 THEN 'Chambre inexistante ou desactivee'
      WHEN -20102 THEN 'Ce numero de chambre est deja utilise'
      WHEN -20103 THEN 'Type de chambre invalide (SIMPLE, DOUBLE, TWIN, FAMILIALE ou SUITE)'
      WHEN -20104 THEN 'La capacite doit etre un entier superieur a 0'
      WHEN -20105 THEN 'Position invalide (FACE_MER, VUE_PARTIELLE ou SANS_VUE)'
      WHEN -20106 THEN 'Le prix de la nuit doit etre superieur ou egal a 0'
      WHEN -20107 THEN 'Suppression impossible : la chambre a une reservation confirmee en cours ou a venir'
      WHEN -20108 THEN 'Equipement inexistant'
      WHEN -20109 THEN 'Cet equipement est deja associe a la chambre'
      WHEN -20110 THEN 'Cet equipement n''est pas associe a la chambre'
      WHEN -20111 THEN 'Capacite inferieure au nombre de personnes d''une reservation confirmee'
      WHEN -20112 THEN 'La chambre est occupee par un sejour en cours'
      WHEN -20113 THEN 'La chambre n''est pas en maintenance'
      WHEN -20114 THEN 'Operation non autorisee : seul le chef receptionniste gere les chambres'
      WHEN -20115 THEN 'Periode invalide : renseigner les deux dates, la fin apres le debut'
      -- Reservations
      WHEN -20201 THEN 'Reservation inexistante'
      WHEN -20202 THEN 'Client inexistant'
      WHEN -20203 THEN 'La reservation doit comporter au moins une nuitee (depart apres arrivee)'
      WHEN -20204 THEN 'La date d''arrivee doit etre superieure ou egale a la date du jour'
      WHEN -20205 THEN 'Acompte invalide : obligatoire, superieur a 0 et inferieur ou egal au montant total'
      WHEN -20206 THEN 'Nombre de personnes invalide ou superieur a la capacite de la chambre'
      WHEN -20207 THEN 'Chambre indisponible sur la periode demandee'
      WHEN -20208 THEN 'Seule une reservation CONFIRMEE peut etre modifiee ou annulee'
      WHEN -20209 THEN 'Role non autorise : seuls les receptionnistes et le chef receptionniste gerent les reservations'
      WHEN -20210 THEN 'Seul le chef receptionniste peut annuler manuellement une reservation'
      WHEN -20211 THEN 'Utilisateur inconnu ou employe inactif'
      WHEN -20212 THEN 'Annulation impossible : le sejour a deja commence ou commence aujourd''hui'
      WHEN -20213 THEN 'Reservation introuvable ou supprimee logiquement'
      -- Nettoyages
      WHEN -20301 THEN 'Nettoyage inexistant pour cette chambre et cette date'
      WHEN -20302 THEN 'Employe invalide : il doit etre une femme de chambre en service (ACTIF)'
      WHEN -20303 THEN 'Cette chambre est deja affectee ce jour a un autre employe'
      WHEN -20304 THEN 'Second nettoyage impossible : le premier nettoyage du jour n''est pas termine'
      WHEN -20305 THEN 'La raison (observation) est obligatoire pour un second nettoyage le meme jour'
      WHEN -20306 THEN 'Limite atteinte : 5 chambres maximum par employe et par demi-journee'
      WHEN -20307 THEN 'Demi-journee invalide (MATIN ou APRES_MIDI)'
      WHEN -20308 THEN 'La date de nettoyage ne peut pas etre dans le passe'
      WHEN -20309 THEN 'Modification possible uniquement le jour meme du nettoyage'
      WHEN -20310 THEN 'Changement d''etat interdit : ordre impose PROGRAMMER -> ENCOURS -> TERMINER'
      WHEN -20311 THEN 'Ce nettoyage est annule et ne peut plus etre modifie'
      WHEN -20312 THEN 'Operation non autorisee pour votre role'
      WHEN -20313 THEN 'Seul un nettoyage a l''etat PROGRAMMER peut etre annule'
      WHEN -20314 THEN 'Vous ne pouvez gerer que vos propres nettoyages'
      WHEN -20315 THEN 'Nombre de nettoyages invalide (entier superieur ou egal a 1)'
      -- Clients
      WHEN -20401 THEN 'Le nom du client est obligatoire'
      WHEN -20402 THEN 'Type de client invalide (PHYSIQUE ou MORALE)'
      WHEN -20403 THEN 'Le prenom est obligatoire pour une personne physique'
      WHEN -20404 THEN 'Numero de telephone invalide (format tunisien attendu)'
      WHEN -20405 THEN 'Adresse email invalide'
      WHEN -20406 THEN 'Ce numero de telephone est deja utilise par un autre client'
      WHEN -20407 THEN 'Cette adresse email est deja utilisee par un autre client'
      WHEN -20408 THEN 'Suppression impossible : le client a des reservations en cours ou a venir'
      WHEN -20409 THEN 'Ce client est deja desactive'
      WHEN -20410 THEN 'Un client avec ce nom et ce prenom existe deja'
      ELSE 'Erreur applicative inconnue'
    END;
    RETURN v_txt;
  END msg;

  PROCEDURE lever(p_code IN NUMBER, p_detail IN VARCHAR2 DEFAULT NULL) IS
  BEGIN
    IF p_detail IS NULL THEN
      RAISE_APPLICATION_ERROR(p_code, msg(p_code));
    ELSE
      RAISE_APPLICATION_ERROR(p_code, SUBSTR(msg(p_code) || ' [' || p_detail || ']', 1, 2000));
    END IF;
  END lever;

  PROCEDURE info(p_texte IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(p_texte);
  END info;

  FUNCTION texte_confirmation(p_nom     IN VARCHAR2,
                              p_num     IN NUMBER,
                              p_chambre IN VARCHAR2,
                              p_arrivee IN DATE,
                              p_depart  IN DATE,
                              p_acompte IN NUMBER) RETURN VARCHAR2 IS
  BEGIN
    RETURN SUBSTR('Bonjour ' || p_nom || ', votre reservation numero ' || p_num
                  || ' est confirmee : chambre ' || p_chambre
                  || ' du ' || TO_CHAR(p_arrivee, 'DD/MM/YYYY')
                  || ' au ' || TO_CHAR(p_depart, 'DD/MM/YYYY')
                  || '. Acompte recu : ' || TO_CHAR(p_acompte, 'FM999990.00')
                  || ' TND. Merci de votre confiance.', 1, 500);
  END texte_confirmation;

  FUNCTION texte_rappel(p_nom     IN VARCHAR2,
                        p_num     IN NUMBER,
                        p_chambre IN VARCHAR2,
                        p_arrivee IN DATE) RETURN VARCHAR2 IS
  BEGIN
    RETURN SUBSTR('Bonjour ' || p_nom || ', rappel : votre sejour (reservation numero '
                  || p_num || ', chambre ' || p_chambre || ') commence le '
                  || TO_CHAR(p_arrivee, 'DD/MM/YYYY') || '. A bientot !', 1, 500);
  END texte_rappel;

  FUNCTION texte_annulation(p_nom          IN VARCHAR2,
                            p_num          IN NUMBER,
                            p_remboursable IN NUMBER) RETURN VARCHAR2 IS
  BEGIN
    RETURN SUBSTR('Bonjour ' || p_nom || ', votre reservation numero ' || p_num
                  || ' est annulee. '
                  || CASE WHEN p_remboursable = 1
                          THEN 'Votre acompte vous sera rembourse.'
                          ELSE 'Conformement aux conditions d''annulation, l''acompte est conserve par l''hotel.'
                     END, 1, 500);
  END texte_annulation;

END PKG_MESSAGES;
/

SHOW ERRORS PACKAGE PKG_MESSAGES
SHOW ERRORS PACKAGE BODY PKG_MESSAGES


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
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 08 : triggers sur RESERVATION + job quotidien
-- Prerequis : scripts 01 a 07 executes (07 recompile avec
--             PKG_CHAMBRE.synchroniser_statuts).
-- A executer avec la connexion HOTEL (F5). Rejouable.
-- ---------------------------------------------------------------------
-- 1. TRG_RESERVATION_STATUT_CHAMBRE : statut de la chambre
--      * OCCUPEE des le debut du sejour, a condition que la reservation
--        soit CONFIRMEE et que la chambre soit DISPONIBLE
--      * DISPONIBLE a la fin du sejour (reservation TERMINEE), ou si un
--        sejour commence est annule
--      * Choix assume : une chambre en MAINTENANCE n'est PAS basculee
--        automatiquement en OCCUPEE. Il faut d'abord terminer la
--        maintenance via PKG_CHAMBRE.fin_maintenance.
-- 2. TRG_RESERVATION_HISTORIQUE : alimente MOUVEMENTS_RESERVATION
--      (creation, modification des dates, annulation, fin de sejour)
-- 2bis. TRG_DDL_GESTHOTEL : journalise les evenements LDD (CREATE, ALTER,
--      DROP, TRUNCATE) sur RESERVATION, CHAMBRE et NETTOYAGE.
-- 3. JOB_SYNCHRO_STATUTS_CHAMBRES : un trigger ne se declenche pas a une
--    date ; le job quotidien (00h05) termine les sejours echus et passe
--    les chambres a OCCUPEE le jour d'arrivee. Les scripts 10 et 11
--    remplaceront son job_action pour y ajouter les annulations no-show,
--    les rappels et la planification automatique des nettoyages.
-- Aucun des deux triggers ne lit la table RESERVATION : pas d'erreur
-- de table en mutation (ORA-04091).
-- =====================================================================
SET DEFINE OFF;

-- ---------------------------------------------------------------------
-- 1. Statut de la chambre
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER TRG_RESERVATION_STATUT_CHAMBRE
AFTER INSERT OR UPDATE OF STATUT, DATE_ARRIVEE, DATE_DEPART, NumChambre ON RESERVATION
FOR EACH ROW
DECLARE
  v_today        DATE := TRUNC(SYSDATE);
  v_new_en_cours BOOLEAN := FALSE;
  v_old_en_cours BOOLEAN := FALSE;
BEGIN
  v_new_en_cours := (:NEW.STATUT = 'CONFIRMEE'
                     AND :NEW.DATE_ARRIVEE <= v_today
                     AND :NEW.DATE_DEPART  >  v_today);

  IF UPDATING THEN
    v_old_en_cours := (:OLD.STATUT = 'CONFIRMEE'
                       AND :OLD.DATE_ARRIVEE <= v_today
                       AND :OLD.DATE_DEPART  >  v_today);

    IF :OLD.STATUT = 'CONFIRMEE'
       AND ((:NEW.STATUT = 'TERMINEE' AND :OLD.DATE_ARRIVEE <= v_today)
            OR (:NEW.STATUT = 'ANNULEE' AND v_old_en_cours)) THEN
      -- Fin du sejour, ou annulation d'un sejour deja commence
      UPDATE CHAMBRE SET STATUT = 'DISPONIBLE'
       WHERE NumChambre = :OLD.NumChambre AND STATUT = 'OCCUPEE';

    ELSIF v_old_en_cours AND :NEW.STATUT = 'CONFIRMEE'
          AND (NOT v_new_en_cours OR :OLD.NumChambre <> :NEW.NumChambre) THEN
      -- Dates ou chambre modifiees : l'ancienne chambre n'est plus occupee
      UPDATE CHAMBRE SET STATUT = 'DISPONIBLE'
       WHERE NumChambre = :OLD.NumChambre AND STATUT = 'OCCUPEE';
    END IF;
  END IF;

  IF v_new_en_cours THEN
    -- Sejour confirme en cours : la chambre est occupee.
    -- CHOIX ASSUME : une chambre en MAINTENANCE n'est pas modifiee
    -- automatiquement (il faut d'abord appeler PKG_CHAMBRE.fin_maintenance
    -- pour la remettre en DISPONIBLE, puis le job ou une synchro la
    -- basculera en OCCUPEE).
    UPDATE CHAMBRE SET STATUT = 'OCCUPEE'
     WHERE NumChambre = :NEW.NumChambre AND STATUT = 'DISPONIBLE';
  END IF;
END TRG_RESERVATION_STATUT_CHAMBRE;
/

-- ---------------------------------------------------------------------
-- 2. Historique des reservations
--    On historise : CREATION, ANNULATION, MODIFICATION des dates,
--    et TERMINEE (fin de sejour) pour disposer d'une trace complete.
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER TRG_RESERVATION_HISTORIQUE
AFTER INSERT OR UPDATE OF STATUT, DATE_ARRIVEE, DATE_DEPART ON RESERVATION
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    INSERT INTO MOUVEMENTS_RESERVATION
           (IdMvt, DATE_MVT, TypeMvt, NumReserv, IdClt, MONTANT_RESERV, DATE_DEB, DATE_FIN)
    VALUES (SEQ_MVT_RESERV.NEXTVAL, SYSDATE, 'CREATION', :NEW.NumReserv, :NEW.IdClt,
            :NEW.MONTANT_RESERV, :NEW.DATE_ARRIVEE, :NEW.DATE_DEPART);

  ELSIF :OLD.STATUT <> 'ANNULEE' AND :NEW.STATUT = 'ANNULEE' THEN
    INSERT INTO MOUVEMENTS_RESERVATION
           (IdMvt, DATE_MVT, TypeMvt, NumReserv, IdClt, MONTANT_RESERV, DATE_DEB, DATE_FIN)
    VALUES (SEQ_MVT_RESERV.NEXTVAL, SYSDATE, 'ANNULATION', :OLD.NumReserv, :OLD.IdClt,
            :OLD.MONTANT_RESERV, :OLD.DATE_ARRIVEE, :OLD.DATE_DEPART);

  ELSIF :OLD.STATUT <> 'TERMINEE' AND :NEW.STATUT = 'TERMINEE' THEN
    -- Fin de sejour : trace explicite (meme si les dates n'ont pas change)
    INSERT INTO MOUVEMENTS_RESERVATION
           (IdMvt, DATE_MVT, TypeMvt, NumReserv, IdClt, MONTANT_RESERV, DATE_DEB, DATE_FIN)
    VALUES (SEQ_MVT_RESERV.NEXTVAL, SYSDATE, 'MODIFICATION', :OLD.NumReserv, :OLD.IdClt,
            :OLD.MONTANT_RESERV, :OLD.DATE_ARRIVEE, :OLD.DATE_DEPART);

  ELSIF :OLD.DATE_ARRIVEE <> :NEW.DATE_ARRIVEE OR :OLD.DATE_DEPART <> :NEW.DATE_DEPART THEN
    -- On historise les anciennes dates
    INSERT INTO MOUVEMENTS_RESERVATION
           (IdMvt, DATE_MVT, TypeMvt, NumReserv, IdClt, MONTANT_RESERV, DATE_DEB, DATE_FIN)
    VALUES (SEQ_MVT_RESERV.NEXTVAL, SYSDATE, 'MODIFICATION', :OLD.NumReserv, :OLD.IdClt,
            :OLD.MONTANT_RESERV, :OLD.DATE_ARRIVEE, :OLD.DATE_DEPART);
  END IF;
END TRG_RESERVATION_HISTORIQUE;
/

SHOW ERRORS TRIGGER TRG_RESERVATION_STATUT_CHAMBRE
SHOW ERRORS TRIGGER TRG_RESERVATION_HISTORIQUE

-- ---------------------------------------------------------------------
-- 2bis. Journal des evenements LDD (alertes)
--    Trace les CREATE/ALTER/DROP/TRUNCATE sur les tables sensibles.
--    WHEN OTHERS THEN NULL : un incident de journalisation ne doit
--    jamais bloquer une operation DDL legitime.
-- ---------------------------------------------------------------------
CREATE OR REPLACE TRIGGER TRG_DDL_GESTHOTEL
AFTER DDL ON SCHEMA
DECLARE
  v_details VARCHAR2(4000);
BEGIN
  IF UPPER(ORA_DICT_OBJ_NAME) IN ('RESERVATION', 'CHAMBRE', 'NETTOYAGE') THEN
    v_details := 'Evenement ' || ORA_SYSEVENT || ' sur ' || ORA_DICT_OBJ_TYPE;
    INSERT INTO JOURNAL_ALERTES
           (IdAlerte, DATE_ALERTE, TYPE_EVENEMENT, TYPE_OBJET, NOM_OBJET, UTILISATEUR, DETAILS)
    VALUES (SEQ_ALERTES.NEXTVAL, SYSDATE, ORA_SYSEVENT, ORA_DICT_OBJ_TYPE,
            ORA_DICT_OBJ_NAME, ORA_LOGIN_USER, v_details);
  END IF;
EXCEPTION
  WHEN OTHERS THEN
    NULL;
END TRG_DDL_GESTHOTEL;
/

SHOW ERRORS TRIGGER TRG_DDL_GESTHOTEL

-- ---------------------------------------------------------------------
-- 3. Job quotidien (necessite le privilege CREATE JOB)
-- Si vous obtenez ORA-01031, connectez-vous en SYSTEM et executez :
--     GRANT CREATE JOB TO hotel;
-- puis relancez ce bloc.
-- ---------------------------------------------------------------------
BEGIN
  BEGIN
    DBMS_SCHEDULER.DROP_JOB(job_name => 'JOB_SYNCHRO_STATUTS_CHAMBRES', force => TRUE);
  EXCEPTION
    WHEN OTHERS THEN NULL;  -- le job n'existait pas encore
  END;

  DBMS_SCHEDULER.CREATE_JOB(
    job_name        => 'JOB_SYNCHRO_STATUTS_CHAMBRES',
    job_type        => 'PLSQL_BLOCK',
    job_action      => 'BEGIN PKG_CHAMBRE.synchroniser_statuts; END;',
    start_date      => SYSTIMESTAMP,
    repeat_interval => 'FREQ=DAILY;BYHOUR=0;BYMINUTE=5;BYSECOND=0',
    enabled         => TRUE,
    comments        => 'Fin des sejours echus et statut OCCUPEE le jour d''arrivee');
END;
/

SELECT JOB_NAME, ENABLED, REPEAT_INTERVAL, NEXT_RUN_DATE
FROM USER_SCHEDULER_JOBS;

-- =====================================================================
-- JEUX D'ESSAI (a lancer un par un, en decommentant)
-- Ils modifient les donnees : c'est voulu, les tests de 05b restent OK.
-- =====================================================================
/*
SET SERVEROUTPUT ON;

-- A. Un sejour qui commence aujourd'hui : la chambre 104 doit passer OCCUPEE
--    et un mouvement CREATION doit apparaitre (trigger historique)
INSERT INTO RESERVATION (NumReserv, IdClt, NumChambre, NbrPersonne, DATE_ARRIVEE, DATE_DEPART,
                         DATE_RESERVATION, STATUT, MONTANT_TOTAL, MONTANT_RESERV)
VALUES (SEQ_RESERVATION.NEXTVAL, (SELECT IdClt FROM CLIENT WHERE NomClt = 'Tlili'), '104', 2,
        TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, SYSDATE, 'CONFIRMEE', 230, 60);
SELECT NumChambre, STATUT FROM CHAMBRE WHERE NumChambre = '104';
SELECT TypeMvt, NumReserv, DATE_MVT FROM MOUVEMENTS_RESERVATION
 WHERE NumReserv = (SELECT MAX(NumReserv) FROM RESERVATION);

-- B. Fin du sejour : on termine cette reservation, la chambre 104 redevient DISPONIBLE
--    (le trigger STATUT_CHAMBRE la libere, et le trigger HISTORIQUE ajoute
--     un mouvement MODIFICATION puisque TERMINEE est trace)
UPDATE RESERVATION SET STATUT = 'TERMINEE'
 WHERE NumChambre = '104' AND DATE_ARRIVEE = TRUNC(SYSDATE);
SELECT NumChambre, STATUT FROM CHAMBRE WHERE NumChambre = '104';
SELECT TypeMvt, DATE_MVT FROM MOUVEMENTS_RESERVATION
 WHERE NumReserv = (SELECT MAX(NumReserv) FROM RESERVATION)
 ORDER BY IdMvt;

-- C. Annulation d'une reservation future : mouvement ANNULATION, la chambre 304
--    reste DISPONIBLE (le sejour n'avait pas commence)
UPDATE RESERVATION SET STATUT = 'ANNULEE'
 WHERE NumChambre = '304' AND DATE_ARRIVEE = DATE '2026-12-18';
SELECT TypeMvt, DATE_MVT FROM MOUVEMENTS_RESERVATION
 WHERE NumReserv = (SELECT NumReserv FROM RESERVATION
                     WHERE NumChambre = '304' AND DATE_ARRIVEE = DATE '2026-12-18')
 ORDER BY IdMvt;

-- D. Modification de dates : la reservation de la 303 est prolongee d'une nuit
--    (nouveau total = 6 nuits x 380 = 2280), un mouvement MODIFICATION est ajoute
UPDATE RESERVATION SET DATE_DEPART = DATE '2026-12-16', MONTANT_TOTAL = 2280
 WHERE NumChambre = '303' AND DATE_ARRIVEE = DATE '2026-12-10';
SELECT TypeMvt, DATE_DEB, DATE_FIN FROM MOUVEMENTS_RESERVATION
 WHERE NumReserv = (SELECT NumReserv FROM RESERVATION
                     WHERE NumChambre = '303' AND DATE_ARRIVEE = DATE '2026-12-10')
 ORDER BY IdMvt;

-- E. Synchronisation manuelle (ce que fait le job chaque nuit)
EXEC PKG_CHAMBRE.synchroniser_statuts;
*/

-- =====================================================================
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 09 : table NOTIFICATION_CLIENT (confirmation, rappel, annulation)
-- Prerequis : script 06 (version 2) execute, car les donnees utilisent
--             PKG_MESSAGES.texte_confirmation / texte_annulation.
-- A executer avec la connexion HOTEL (F5), une seule fois.
-- ---------------------------------------------------------------------
-- L'envoi reel d'un email ou d'un SMS n'est pas disponible dans la base :
-- chaque notification "envoyee" est enregistree dans cette table, qu'une
-- couche applicative (Java) pourrait ensuite transmettre.
--
-- Regle de remboursement (coherente avec PKG_RESERVATION.c_delai_annulation) :
--   l'acompte est rembourse si l'annulation a lieu au moins 2 jours avant
--   la date d'arrivee.
-- =====================================================================
SET DEFINE OFF;

CREATE SEQUENCE SEQ_NOTIFICATION START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE TABLE NOTIFICATION_CLIENT (
    IdNotif      NUMBER,
    IdClt        NUMBER NOT NULL,
    NumReserv    NUMBER NOT NULL,
    TypeNotif    VARCHAR2(15) NOT NULL,
    CANAL        VARCHAR2(10) DEFAULT 'EMAIL' NOT NULL,
    DESTINATAIRE VARCHAR2(100),
    MESSAGE      VARCHAR2(500) NOT NULL,
    DATE_ENVOI   DATE DEFAULT SYSDATE NOT NULL,
    CONSTRAINT PK_NOTIFICATION PRIMARY KEY (IdNotif),
    CONSTRAINT FK_NOTIF_CLIENT FOREIGN KEY (IdClt) REFERENCES CLIENT (IdClt),
    CONSTRAINT FK_NOTIF_RESERV FOREIGN KEY (NumReserv) REFERENCES RESERVATION (NumReserv),
    CONSTRAINT CK_NOTIF_TYPE CHECK (TypeNotif IN ('CONFIRMATION', 'RAPPEL', 'ANNULATION')),
    CONSTRAINT CK_NOTIF_CANAL CHECK (CANAL IN ('EMAIL', 'SMS'))
);

CREATE INDEX IDX_NOTIF_RESERV ON NOTIFICATION_CLIENT (NumReserv, TypeNotif);
CREATE INDEX IDX_NOTIF_CLIENT ON NOTIFICATION_CLIENT (IdClt);

-- ---------------------------------------------------------------------
-- Donnees : une confirmation par reservation existante
-- ---------------------------------------------------------------------
INSERT INTO NOTIFICATION_CLIENT (IdNotif, IdClt, NumReserv, TypeNotif, CANAL, DESTINATAIRE, MESSAGE, DATE_ENVOI)
SELECT SEQ_NOTIFICATION.NEXTVAL, c.IdClt, r.NumReserv, 'CONFIRMATION',
       CASE WHEN c.EmailClt IS NOT NULL THEN 'EMAIL' ELSE 'SMS' END,
       NVL(c.EmailClt, c.TelClt),
       PKG_MESSAGES.texte_confirmation(TRIM(c.PrenomClt || ' ' || c.NomClt), r.NumReserv,
                                       r.NumChambre, r.DATE_ARRIVEE, r.DATE_DEPART, r.MONTANT_RESERV),
       r.DATE_RESERVATION
  FROM RESERVATION r JOIN CLIENT c ON c.IdClt = r.IdClt;

-- Une notification d'annulation pour chaque reservation annulee.
-- Le remboursement est determine par la DATE du mouvement d'annulation
-- par rapport a la DATE D'ARRIVEE (>= 2 jours avant = rembourse).
INSERT INTO NOTIFICATION_CLIENT (IdNotif, IdClt, NumReserv, TypeNotif, CANAL, DESTINATAIRE, MESSAGE, DATE_ENVOI)
SELECT SEQ_NOTIFICATION.NEXTVAL, c.IdClt, r.NumReserv, 'ANNULATION',
       CASE WHEN c.EmailClt IS NOT NULL THEN 'EMAIL' ELSE 'SMS' END,
       NVL(c.EmailClt, c.TelClt),
       PKG_MESSAGES.texte_annulation(
           TRIM(c.PrenomClt || ' ' || c.NomClt),
           r.NumReserv,
           CASE WHEN m.DATE_MVT <= r.DATE_ARRIVEE - 2 THEN 1 ELSE 0 END),
       m.DATE_MVT
  FROM RESERVATION r
  JOIN CLIENT c ON c.IdClt = r.IdClt
  JOIN MOUVEMENTS_RESERVATION m
    ON m.NumReserv = r.NumReserv
   AND m.TypeMvt = 'ANNULATION'
 WHERE r.STATUT = 'ANNULEE';

-- Un rappel pour les reservations confirmees dont l'arrivee est dans les
-- 10 jours (arrivee entre le 01/12 et le 14/12/2026) : on n'envoie le
-- rappel qu'une fois par reservation (anti-doublon si le script est relance).
INSERT INTO NOTIFICATION_CLIENT (IdNotif, IdClt, NumReserv, TypeNotif, CANAL, DESTINATAIRE, MESSAGE, DATE_ENVOI)
SELECT SEQ_NOTIFICATION.NEXTVAL, c.IdClt, r.NumReserv, 'RAPPEL',
       CASE WHEN c.EmailClt IS NOT NULL THEN 'EMAIL' ELSE 'SMS' END,
       NVL(c.EmailClt, c.TelClt),
       PKG_MESSAGES.texte_rappel(TRIM(c.PrenomClt || ' ' || c.NomClt), r.NumReserv,
                                 r.NumChambre, r.DATE_ARRIVEE),
       TRUNC(SYSDATE)   -- date d'envoi = aujourd'hui (et non date d'arrivee - 2)
  FROM RESERVATION r JOIN CLIENT c ON c.IdClt = r.IdClt
 WHERE r.STATUT = 'CONFIRMEE'
   AND r.DATE_ARRIVEE BETWEEN DATE '2026-12-01' AND DATE '2026-12-14'
   AND NOT EXISTS (SELECT 1 FROM NOTIFICATION_CLIENT n
                    WHERE n.NumReserv = r.NumReserv
                      AND n.TypeNotif = 'RAPPEL');

COMMIT;

-- ---------------------------------------------------------------------
-- Verification
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS nb_notifications FROM NOTIFICATION_CLIENT;
SELECT TypeNotif, CANAL, COUNT(*) AS nb
FROM NOTIFICATION_CLIENT
GROUP BY TypeNotif, CANAL
ORDER BY TypeNotif, CANAL;

-- Apercu des 3 dernieres notifications (ORDER BY dans une sous-requete
-- pour garantir l'ordre avec ROWNUM)
SELECT IdNotif, TypeNotif, SUBSTR(MESSAGE, 1, 90) AS debut_message
FROM (SELECT IdNotif, TypeNotif, MESSAGE
      FROM NOTIFICATION_CLIENT
      ORDER BY IdNotif DESC)
WHERE ROWNUM <= 3;

-- Controle de coherence : pour chaque annulation, le message doit dire
-- "rembourse" si et seulement si l'annulation a eu lieu >= 2 jours avant.
SELECT r.NumReserv,
       TO_CHAR(m.DATE_MVT,       'DD/MM/YYYY') AS date_annulation,
       TO_CHAR(r.DATE_ARRIVEE,   'DD/MM/YYYY') AS date_arrivee,
       CASE WHEN m.DATE_MVT <= r.DATE_ARRIVEE - 2 THEN 'REMBOURSE' ELSE 'CONSERVE' END AS attendu,
       CASE WHEN n.MESSAGE LIKE '%rembourse%' THEN 'REMBOURSE'
            WHEN n.MESSAGE LIKE '%conserve%'  THEN 'CONSERVE'
            ELSE '??' END AS message
  FROM RESERVATION r
  JOIN MOUVEMENTS_RESERVATION m ON m.NumReserv = r.NumReserv AND m.TypeMvt = 'ANNULATION'
  JOIN NOTIFICATION_CLIENT   n ON n.NumReserv = r.NumReserv AND n.TypeNotif = 'ANNULATION'
 WHERE r.STATUT = 'ANNULEE'
 ORDER BY r.NumReserv;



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

  FUNCTION rechercher(p_login   IN VARCHAR2,           -- AJOUT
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
    -- AJOUT : controle d'acces en lecture (chef, receptionniste ou admin)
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

  PROCEDURE modifier(p_login       IN VARCHAR2,
                     p_chambre     IN VARCHAR2,
                     p_date        IN DATE,
                     p_nombre      IN NUMBER   DEFAULT NULL,
                     p_etat        IN VARCHAR2 DEFAULT NULL,
                     p_observation IN VARCHAR2 DEFAULT NULL) IS
    v_role UTILISATEUR.ROLE%TYPE;
    v_emp  NUMBER;
    v_n    NETTOYAGE%ROWTYPE;
    v_nb   NUMBER;
    v_obs  NETTOYAGE.OBSERVATION%TYPE;
    v_etat NETTOYAGE.EtatNet%TYPE;
    v_new  VARCHAR2(20);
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

  -- CORRECTION 1 : réceptionniste autorisé à consulter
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
    -- Consultation : admin, chef, receptionniste, femme de chambre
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