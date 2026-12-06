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

-- ---------------------------------------------------------------------
-- 2. EQUIPEMENT (15 lignes, id par sequence)
-- ---------------------------------------------------------------------
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Climatisation');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Wi-Fi');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Television ecran plat');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Minibar');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Coffre-fort');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Balcon');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Terrasse privee');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Baignoire');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Douche italienne');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Seche-cheveux');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Machine a cafe');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Bureau de travail');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Lit bebe sur demande');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Kitchenette');
INSERT INTO EQUIPEMENT VALUES (SEQ_EQUIPEMENT.NEXTVAL, 'Jacuzzi');

-- ---------------------------------------------------------------------
-- 3. CHAMBRE (15 lignes, prix en TND par nuit)
-- Colonnes : NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT
-- ---------------------------------------------------------------------
-- Etage 1
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('101', 'SIMPLE',    1, 'SANS_VUE',      120, 'DISPONIBLE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('102', 'DOUBLE',    2, 'VUE_PARTIELLE', 180, 'OCCUPEE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('103', 'TWIN',      2, 'SANS_VUE',      160, 'DISPONIBLE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('104', 'DOUBLE',    2, 'FACE_MER',      230, 'DISPONIBLE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('105', 'FAMILIALE', 4, 'VUE_PARTIELLE', 290, 'DISPONIBLE');

-- Etage 2
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('201', 'SIMPLE',    1, 'VUE_PARTIELLE', 135, 'DISPONIBLE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('202', 'DOUBLE',    2, 'FACE_MER',      250, 'DISPONIBLE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('203', 'TWIN',      2, 'VUE_PARTIELLE', 190, 'OCCUPEE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('204', 'FAMILIALE', 5, 'FACE_MER',      340, 'DISPONIBLE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('205', 'DOUBLE',    3, 'SANS_VUE',      175, 'MAINTENANCE');

-- Etage 3
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('301', 'SUITE',     3, 'FACE_MER',      480, 'OCCUPEE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('302', 'SUITE',     4, 'FACE_MER',      560, 'DISPONIBLE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('303', 'FAMILIALE', 6, 'VUE_PARTIELLE', 380, 'DISPONIBLE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('304', 'DOUBLE',    2, 'FACE_MER',      270, 'DISPONIBLE');
INSERT INTO CHAMBRE (NumChambre, TypeChambre, CAPACITE, POSITION_MER, PRIX_NUIT, STATUT)
VALUES ('305', 'SIMPLE',    1, 'SANS_VUE',      125, 'DISPONIBLE');

-- ---------------------------------------------------------------------
-- 4. CHAMBRE_EQUIPEMENT (une requete par chambre, equipements retrouves
--    par leur libelle : independant des identifiants generes)
-- ---------------------------------------------------------------------
INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '101', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Douche italienne', 'Seche-cheveux', 'Bureau de travail');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '102', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Minibar', 'Douche italienne', 'Seche-cheveux');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '103', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Douche italienne');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '104', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Minibar', 'Balcon', 'Baignoire', 'Machine a cafe');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '105', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Baignoire', 'Lit bebe sur demande', 'Kitchenette');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '201', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Douche italienne', 'Bureau de travail');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '202', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Minibar', 'Balcon', 'Coffre-fort', 'Machine a cafe');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '203', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Minibar', 'Douche italienne');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '204', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Balcon', 'Baignoire', 'Kitchenette', 'Lit bebe sur demande', 'Coffre-fort');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '205', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Seche-cheveux');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '301', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Minibar', 'Coffre-fort', 'Terrasse privee', 'Baignoire', 'Machine a cafe', 'Bureau de travail');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '302', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Minibar', 'Coffre-fort', 'Terrasse privee', 'Jacuzzi', 'Machine a cafe', 'Kitchenette');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '303', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Kitchenette', 'Baignoire', 'Lit bebe sur demande', 'Balcon');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '304', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Minibar', 'Balcon', 'Douche italienne');

INSERT INTO CHAMBRE_EQUIPEMENT (NumChambre, IdEquip)
SELECT '305', IdEquip FROM EQUIPEMENT
WHERE LibelleEquip IN ('Climatisation', 'Wi-Fi', 'Television ecran plat', 'Douche italienne');

COMMIT;

-- ---------------------------------------------------------------------
-- 5. Verification
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS nb_equipements FROM EQUIPEMENT;
SELECT COUNT(*) AS nb_chambres FROM CHAMBRE;
SELECT COUNT(*) AS nb_liens FROM CHAMBRE_EQUIPEMENT;
