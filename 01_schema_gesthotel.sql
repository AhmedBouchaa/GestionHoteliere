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

-- ---------------------------------------------------------------------
-- 11. Initialisation du journal des alertes (15 lignes minimum)
-- ---------------------------------------------------------------------
INSERT INTO JOURNAL_ALERTES (IdAlerte, DATE_ALERTE, TYPE_EVENEMENT, TYPE_OBJET, NOM_OBJET, UTILISATEUR, DETAILS)
SELECT SEQ_ALERTES.NEXTVAL, SYSDATE, 'CREATE', OBJECT_TYPE, OBJECT_NAME, USER,
       'Creation lors de l''initialisation du schema'
  FROM (SELECT OBJECT_NAME, OBJECT_TYPE FROM USER_OBJECTS
         WHERE OBJECT_TYPE IN ('TABLE', 'SEQUENCE', 'INDEX')
           AND OBJECT_NAME NOT LIKE 'SYS_%'
           AND OBJECT_NAME NOT LIKE 'BIN$%'
         ORDER BY OBJECT_TYPE, OBJECT_NAME)
 WHERE ROWNUM <= 15;

COMMIT;
