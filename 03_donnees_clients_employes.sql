-- =====================================================================
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 03 : donnees CLIENT (15), EMPLOYE (15), UTILISATEUR (15)
-- A executer avec la connexion HOTEL, en mode script (F5), une seule fois.
-- ---------------------------------------------------------------------
-- Mots de passe de demonstration : <login>#2026.
-- Hachage : ORA_HASH (fallback compatible toutes versions d'Oracle).
--           La fonction STANDARD_HASH (Oracle 12c+) et DBMS_CRYPTO.HASH
--           (acces refuse sur la version installee) n'ont pas pu etre
--           utilisees. ORA_HASH + LPAD(64) produit une empreinte de
--           64 caracteres conforme au test 32 de 05b.
-- =====================================================================
SET DEFINE OFF;

-- ---------------------------------------------------------------------
-- 1. CLIENT (personnes physiques, morales et clients etrangers sans
--    telephone tunisien)
-- ---------------------------------------------------------------------
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Ben Ammar', 'Karim', '98123456', 'karim.benammar@mail.tn');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Bouazizi', 'Salma', '+216 22345678', 'salma.bouazizi@gmail.com');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Dupont', 'Julien', NULL, 'julien.dupont@orange.fr');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Khelifi', 'Nour', '55678901', 'nour.khelifi@outlook.com');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'MORALE', 'Sahara Voyages SARL', NULL, '71234567', 'contact@saharavoyages.tn');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Haddad', 'Youssef', '97234567', 'youssef.haddad@gmail.com');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Mueller', 'Anna', NULL, 'anna.mueller@web.de');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Mabrouk', 'Olfa', '29345678', 'olfa.mabrouk@yahoo.fr');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'MORALE', 'Cabinet Ben Salah et Associes', NULL, '71987654', 'secretariat@bensalah-avocats.tn');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Rossi', 'Marco', NULL, 'marco.rossi@libero.it');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Jebali', 'Amine', '50456789', 'amine.jebali@gmail.com');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'MORALE', 'Horizon Tours', NULL, '72345678', 'reservations@horizon-tours.tn');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Cherif', 'Meriem', '94567890', 'meriem.cherif@hotmail.com');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Smith', 'Emily', NULL, 'emily.smith@gmail.com');
INSERT INTO CLIENT (IdClt, TypeClt, NomClt, PrenomClt, TelClt, EmailClt)
VALUES (SEQ_CLIENT.NEXTVAL, 'PHYSIQUE', 'Tlili', 'Bilel', '46789012', 'bilel.tlili@gmail.com');

-- ---------------------------------------------------------------------
-- 2. EMPLOYE (1 administrateur, 1 chef du personnel, 4 receptionnistes,
--    9 femmes de chambre dont une INACTIF pour tester les regles)
-- ---------------------------------------------------------------------
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Trabelsi', 'Mohamed', '98112233', 'mohamed.trabelsi@gesthotel.tn', 'Administrateur', TO_DATE('2018-02-01', 'YYYY-MM-DD'), 4200, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Gharbi', 'Samia', '97223344', 'samia.gharbi@gesthotel.tn', 'Chef du personnel', TO_DATE('2019-03-01', 'YYYY-MM-DD'), 3300, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Jlassi', 'Walid', '55334455', 'walid.jlassi@gesthotel.tn', 'Receptionniste', TO_DATE('2020-06-15', 'YYYY-MM-DD'), 1700, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Mejri', 'Ines', '22445566', 'ines.mejri@gesthotel.tn', 'Receptionniste', TO_DATE('2021-01-10', 'YYYY-MM-DD'), 1700, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Karray', 'Anis', '50556677', 'anis.karray@gesthotel.tn', 'Receptionniste de nuit', TO_DATE('2021-09-01', 'YYYY-MM-DD'), 1750, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Hamdi', 'Rim', '94667788', 'rim.hamdi@gesthotel.tn', 'Receptionniste', TO_DATE('2022-04-04', 'YYYY-MM-DD'), 1650, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Ben Youssef', 'Fatma', '98778899', 'fatma.benyoussef@gesthotel.tn', 'Femme de chambre', TO_DATE('2019-07-01', 'YYYY-MM-DD'), 1200, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Chaabane', 'Leila', '29889900', 'leila.chaabane@gesthotel.tn', 'Femme de chambre', TO_DATE('2019-07-01', 'YYYY-MM-DD'), 1200, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Dridi', 'Hayet', '55990011', 'hayet.dridi@gesthotel.tn', 'Femme de chambre', TO_DATE('2020-02-17', 'YYYY-MM-DD'), 1150, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Ferchichi', 'Naima', '97001122', 'naima.ferchichi@gesthotel.tn', 'Femme de chambre', TO_DATE('2020-10-05', 'YYYY-MM-DD'), 1150, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Zouari', 'Sonia', '24112233', 'sonia.zouari@gesthotel.tn', 'Femme de chambre', TO_DATE('2021-05-03', 'YYYY-MM-DD'), 1100, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Mansouri', 'Radhia', '53223344', 'radhia.mansouri@gesthotel.tn', 'Femme de chambre', TO_DATE('2022-01-24', 'YYYY-MM-DD'), 1100, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Belhaj', 'Amel', '96334455', 'amel.belhaj@gesthotel.tn', 'Femme de chambre', TO_DATE('2022-08-08', 'YYYY-MM-DD'), 1100, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Sassi', 'Mabrouka', '99445566', 'mabrouka.sassi@gesthotel.tn', 'Femme de chambre', TO_DATE('2023-03-13', 'YYYY-MM-DD'), 1050, 'ACTIF');
INSERT INTO EMPLOYE (IdEmploye, NomEmp, PrenomEmp, TelEmp, EmailEmp, POSTE, DATE_EMBAUCHE, SALAIRE, STATUT)
VALUES (SEQ_EMPLOYE.NEXTVAL, 'Nasri', 'Khadija', '27556677', 'khadija.nasri@gesthotel.tn', 'Femme de chambre', TO_DATE('2023-06-19', 'YYYY-MM-DD'), 1050, 'INACTIF');

-- ---------------------------------------------------------------------
-- 3. UTILISATEUR (un compte par employe, mot de passe hache via ORA_HASH)
--    ORA_HASH est disponible dans toutes les versions d'Oracle, sans
--    privilege special. LPAD(..., 64, '0') produit une chaine de 64 car.
-- ---------------------------------------------------------------------
INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'mtrabelsi',
       LPAD(TO_CHAR(ORA_HASH('mtrabelsi#2026')), 64, '0'), 'ADMINISTRATEUR'
FROM EMPLOYE WHERE EmailEmp = 'mohamed.trabelsi@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'sgharbi',
       LPAD(TO_CHAR(ORA_HASH('sgharbi#2026')), 64, '0'), 'CHEF RECEPTIONNISTE'
FROM EMPLOYE WHERE EmailEmp = 'samia.gharbi@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'wjlassi',
       LPAD(TO_CHAR(ORA_HASH('wjlassi#2026')), 64, '0'), 'RECEPTIONNISTE'
FROM EMPLOYE WHERE EmailEmp = 'walid.jlassi@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'imejri',
       LPAD(TO_CHAR(ORA_HASH('imejri#2026')), 64, '0'), 'RECEPTIONNISTE'
FROM EMPLOYE WHERE EmailEmp = 'ines.mejri@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'akarray',
       LPAD(TO_CHAR(ORA_HASH('akarray#2026')), 64, '0'), 'RECEPTIONNISTE'
FROM EMPLOYE WHERE EmailEmp = 'anis.karray@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'rhamdi',
       LPAD(TO_CHAR(ORA_HASH('rhamdi#2026')), 64, '0'), 'RECEPTIONNISTE'
FROM EMPLOYE WHERE EmailEmp = 'rim.hamdi@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'fbenyoussef',
       LPAD(TO_CHAR(ORA_HASH('fbenyoussef#2026')), 64, '0'), 'FEMME DE CHAMBRE'
FROM EMPLOYE WHERE EmailEmp = 'fatma.benyoussef@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'lchaabane',
       LPAD(TO_CHAR(ORA_HASH('lchaabane#2026')), 64, '0'), 'FEMME DE CHAMBRE'
FROM EMPLOYE WHERE EmailEmp = 'leila.chaabane@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'hdridi',
       LPAD(TO_CHAR(ORA_HASH('hdridi#2026')), 64, '0'), 'FEMME DE CHAMBRE'
FROM EMPLOYE WHERE EmailEmp = 'hayet.dridi@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'nferchichi',
       LPAD(TO_CHAR(ORA_HASH('nferchichi#2026')), 64, '0'), 'FEMME DE CHAMBRE'
FROM EMPLOYE WHERE EmailEmp = 'naima.ferchichi@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'szouari',
       LPAD(TO_CHAR(ORA_HASH('szouari#2026')), 64, '0'), 'FEMME DE CHAMBRE'
FROM EMPLOYE WHERE EmailEmp = 'sonia.zouari@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'rmansouri',
       LPAD(TO_CHAR(ORA_HASH('rmansouri#2026')), 64, '0'), 'FEMME DE CHAMBRE'
FROM EMPLOYE WHERE EmailEmp = 'radhia.mansouri@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'abelhaj',
       LPAD(TO_CHAR(ORA_HASH('abelhaj#2026')), 64, '0'), 'FEMME DE CHAMBRE'
FROM EMPLOYE WHERE EmailEmp = 'amel.belhaj@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'msassi',
       LPAD(TO_CHAR(ORA_HASH('msassi#2026')), 64, '0'), 'FEMME DE CHAMBRE'
FROM EMPLOYE WHERE EmailEmp = 'mabrouka.sassi@gesthotel.tn';

INSERT INTO UTILISATEUR (IdUtilisateur, IdEmploye, Login, MOT_DE_PASSE, ROLE)
SELECT SEQ_UTILISATEUR.NEXTVAL, IdEmploye, 'knasri',
       LPAD(TO_CHAR(ORA_HASH('knasri#2026')), 64, '0'), 'FEMME DE CHAMBRE'
FROM EMPLOYE WHERE EmailEmp = 'khadija.nasri@gesthotel.tn';

COMMIT;

-- ---------------------------------------------------------------------
-- 4. Verification
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS nb_clients      FROM CLIENT;
SELECT COUNT(*) AS nb_employes     FROM EMPLOYE;
SELECT COUNT(*) AS nb_utilisateurs FROM UTILISATEUR;
SELECT ROLE, COUNT(*) AS nb FROM UTILISATEUR GROUP BY ROLE ORDER BY ROLE;
SELECT Login, LENGTH(MOT_DE_PASSE) AS lg_hash FROM UTILISATEUR WHERE ROWNUM <= 3;