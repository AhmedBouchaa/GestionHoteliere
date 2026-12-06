-- =====================================================================
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 05b : verification de la structure, des donnees et des regles
--              metier. Chaque test affiche OK ou ERREUR.
-- A executer avec la connexion HOTEL (F5). Rejouable a tout moment :
-- il ne modifie rien.
-- ---------------------------------------------------------------------
-- Les tests 25, 26 et 27 dependent de la date du jour (SYSDATE) : ils sont
-- calibres pour les donnees chargees le 04/12/2026 et pourront signaler
-- des ecarts normaux plus tard (statuts mis a jour par le trigger/le job).
-- =====================================================================
SET DEFINE OFF;
SET LINESIZE 220;
SET PAGESIZE 100;
COLUMN TEST     FORMAT A74;
COLUMN ATTENDU  FORMAT A12;
COLUMN TROUVE   FORMAT A8;
COLUMN RESULTAT FORMAT A9;

WITH v AS (
  -- ---------------- A. Volumes (15 lignes minimum, sauf EMPLOYE) --------
  SELECT 1 no, 'Nombre de clients' test, '>= 15' attendu, TO_CHAR(n) trouve,
         CASE WHEN n >= 15 THEN 'OK' ELSE 'ERREUR' END resultat
    FROM (SELECT COUNT(*) n FROM CLIENT)
  UNION ALL
  SELECT 2, 'Nombre de chambres', '>= 15', TO_CHAR(n),
         CASE WHEN n >= 15 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM CHAMBRE)
  UNION ALL
  SELECT 3, 'Nombre d''equipements', '>= 15', TO_CHAR(n),
         CASE WHEN n >= 15 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM EQUIPEMENT)
  UNION ALL
  SELECT 4, 'Associations chambre-equipement', '>= 15', TO_CHAR(n),
         CASE WHEN n >= 15 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM CHAMBRE_EQUIPEMENT)
  UNION ALL
  SELECT 5, 'Nombre d''employes (aucun minimum exige)', '> 0', TO_CHAR(n),
         CASE WHEN n > 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM EMPLOYE)
  UNION ALL
  SELECT 6, 'Nombre d''utilisateurs', '>= 15', TO_CHAR(n),
         CASE WHEN n >= 15 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM UTILISATEUR)
  UNION ALL
  SELECT 7, 'Nombre de reservations', '>= 15', TO_CHAR(n),
         CASE WHEN n >= 15 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM RESERVATION)
  UNION ALL
  SELECT 8, 'Nombre de mouvements de reservation', '>= 15', TO_CHAR(n),
         CASE WHEN n >= 15 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM MOUVEMENTS_RESERVATION)
  UNION ALL
  SELECT 9, 'Nombre de nettoyages', '>= 15', TO_CHAR(n),
         CASE WHEN n >= 15 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM NETTOYAGE)

  -- ---------------- B. Structure ---------------------------------------
  UNION ALL
  SELECT 10, 'Tables du projet presentes', '= 11', TO_CHAR(n),
         CASE WHEN n = 11 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM USER_TABLES
           WHERE TABLE_NAME IN ('CLIENT', 'CHAMBRE', 'EQUIPEMENT', 'CHAMBRE_EQUIPEMENT',
                                'EMPLOYE', 'UTILISATEUR', 'RESERVATION',
                                'MOUVEMENTS_RESERVATION', 'NETTOYAGE', 'NOTIFICATION_CLIENT',
                                'JOURNAL_ALERTES'))
  UNION ALL
  SELECT 11, 'Sequences du projet presentes', '= 8', TO_CHAR(n),
         CASE WHEN n = 8 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM USER_SEQUENCES
           WHERE SEQUENCE_NAME IN ('SEQ_CLIENT', 'SEQ_EMPLOYE', 'SEQ_UTILISATEUR',
                                   'SEQ_RESERVATION', 'SEQ_MVT_RESERV', 'SEQ_EQUIPEMENT',
                                   'SEQ_NOTIFICATION', 'SEQ_ALERTES'))
  UNION ALL
  SELECT 12, 'Index de performance (IDX_...)', '= 11', TO_CHAR(n),
         CASE WHEN n = 11 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM USER_INDEXES WHERE INDEX_NAME LIKE 'IDX%')
  UNION ALL
  SELECT 13, 'Contraintes desactivees', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM USER_CONSTRAINTS WHERE STATUS <> 'ENABLED')
  UNION ALL
  SELECT 14, 'Colonne CHAMBRE.ACTIF presente (suppression logique)', '= 1', TO_CHAR(n),
         CASE WHEN n = 1 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM USER_TAB_COLUMNS
           WHERE TABLE_NAME = 'CHAMBRE' AND COLUMN_NAME = 'ACTIF')
  UNION ALL
  SELECT 15, 'Objets PL/SQL invalides (packages, triggers)', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM USER_OBJECTS WHERE STATUS = 'INVALID')
  UNION ALL
  SELECT 16, 'Colonne RESERVATION.ACTIF presente (suppression logique)', '= 1', TO_CHAR(n),
         CASE WHEN n = 1 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM USER_TAB_COLUMNS
           WHERE TABLE_NAME = 'RESERVATION' AND COLUMN_NAME = 'ACTIF')
  UNION ALL
  SELECT 17, 'Table JOURNAL_ALERTES presente', '= 1', TO_CHAR(n),
         CASE WHEN n = 1 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM USER_TABLES WHERE TABLE_NAME = 'JOURNAL_ALERTES')
  UNION ALL
  SELECT 18, 'Trigger TRG_DDL_GESTHOTEL actif', '= 1', TO_CHAR(n),
         CASE WHEN n = 1 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM USER_TRIGGERS
           WHERE TRIGGER_NAME = 'TRG_DDL_GESTHOTEL' AND STATUS = 'ENABLED')
  UNION ALL
  SELECT 19, 'Journal des alertes renseigne', '>= 15', TO_CHAR(n),
         CASE WHEN n >= 15 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM JOURNAL_ALERTES)

  -- ---------------- C. Reservations ------------------------------------
  UNION ALL
  SELECT 20, 'Reservations : montant total different de nuits x prix', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n
            FROM RESERVATION r JOIN CHAMBRE c ON c.NumChambre = r.NumChambre
           WHERE r.MONTANT_TOTAL <> (r.DATE_DEPART - r.DATE_ARRIVEE) * c.PRIX_NUIT)
  UNION ALL
  SELECT 21, 'Reservations : nombre de personnes superieur a la capacite', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n
            FROM RESERVATION r JOIN CHAMBRE c ON c.NumChambre = r.NumChambre
           WHERE r.NbrPersonne > c.CAPACITE)
  UNION ALL
  SELECT 22, 'Reservations CONFIRMEE qui se chevauchent sur une meme chambre', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n
            FROM RESERVATION a JOIN RESERVATION b
              ON a.NumChambre = b.NumChambre AND a.NumReserv < b.NumReserv
           WHERE a.STATUT = 'CONFIRMEE' AND b.STATUT = 'CONFIRMEE'
             AND a.ACTIF = 'O' AND b.ACTIF = 'O'
             AND a.DATE_ARRIVEE < b.DATE_DEPART
             AND b.DATE_ARRIVEE < a.DATE_DEPART)
  UNION ALL
  SELECT 23, 'Reservations sans mouvement CREATION dans l''historique', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM RESERVATION r
           WHERE NOT EXISTS (SELECT 1 FROM MOUVEMENTS_RESERVATION m
                              WHERE m.NumReserv = r.NumReserv AND m.TypeMvt = 'CREATION'))
  UNION ALL
  SELECT 24, 'Reservations ANNULEE sans mouvement ANNULATION', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM RESERVATION r
           WHERE r.STATUT = 'ANNULEE'
             AND NOT EXISTS (SELECT 1 FROM MOUVEMENTS_RESERVATION m
                              WHERE m.NumReserv = r.NumReserv AND m.TypeMvt = 'ANNULATION'))
  UNION ALL
  SELECT 25, 'Chambres OCCUPEE sans sejour en cours (date du jour)', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM CHAMBRE c
           WHERE c.STATUT = 'OCCUPEE'
              AND NOT EXISTS (SELECT 1 FROM RESERVATION r
                               WHERE r.NumChambre = c.NumChambre AND r.STATUT = 'CONFIRMEE'
                                 AND r.ACTIF = 'O'
                                 AND r.DATE_ARRIVEE <= TRUNC(SYSDATE)
                                 AND r.DATE_DEPART  >  TRUNC(SYSDATE)))
  UNION ALL
  SELECT 26, 'Sejours en cours dont la chambre n''est pas OCCUPEE (date du jour)', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n
            FROM RESERVATION r JOIN CHAMBRE c ON c.NumChambre = r.NumChambre
           WHERE r.STATUT = 'CONFIRMEE'
             AND r.ACTIF = 'O'
             AND r.DATE_ARRIVEE <= TRUNC(SYSDATE)
             AND r.DATE_DEPART  >  TRUNC(SYSDATE)
             AND c.STATUT <> 'OCCUPEE')
  UNION ALL
  SELECT 27, 'Reservations TERMINEE avec depart dans le futur', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM RESERVATION
           WHERE STATUT = 'TERMINEE' AND ACTIF = 'O' AND DATE_DEPART > TRUNC(SYSDATE))

  -- ---------------- D. Chambres, clients, employes, utilisateurs --------
  UNION ALL
  SELECT 28, 'Chambres actives sans aucun equipement', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM CHAMBRE c
           WHERE c.ACTIF = 'O'
             AND NOT EXISTS (SELECT 1 FROM CHAMBRE_EQUIPEMENT ce WHERE ce.NumChambre = c.NumChambre))
  UNION ALL
  SELECT 29, 'Clients en doublon (meme nom et meme prenom)', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n
             FROM (SELECT UPPER(NomClt) AS nom_u, UPPER(PrenomClt) AS prenom_u
                     FROM CLIENT
                    GROUP BY UPPER(NomClt), UPPER(PrenomClt)
                   HAVING COUNT(*) > 1))
  UNION ALL
  SELECT 30, 'Telephones ou emails invalides (clients et employes)', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT (SELECT COUNT(*) FROM CLIENT
                   WHERE (TelClt IS NOT NULL
                          AND NOT REGEXP_LIKE(TelClt, '^(\+216 ?)?[2-579][0-9]{7}$'))
                      OR (EmailClt IS NOT NULL
                          AND NOT REGEXP_LIKE(EmailClt, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')))
                + (SELECT COUNT(*) FROM EMPLOYE
                    WHERE (TelEmp IS NOT NULL
                           AND NOT REGEXP_LIKE(TelEmp, '^(\+216 ?)?[2-579][0-9]{7}$'))
                       OR (EmailEmp IS NOT NULL
                           AND NOT REGEXP_LIKE(EmailEmp, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')))
                AS n
            FROM DUAL)
  UNION ALL
  SELECT 31, 'Employes sans compte utilisateur', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM EMPLOYE e
           WHERE NOT EXISTS (SELECT 1 FROM UTILISATEUR u WHERE u.IdEmploye = e.IdEmploye))
  UNION ALL
  SELECT 32, 'Comptes dont le mot de passe n''est pas un hash de 64 caracteres', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM UTILISATEUR WHERE LENGTH(MOT_DE_PASSE) <> 64)
  UNION ALL
  SELECT 33, 'Role incoherent avec le poste (femme de chambre)', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n
            FROM UTILISATEUR u JOIN EMPLOYE e ON e.IdEmploye = u.IdEmploye
           WHERE (u.ROLE = 'FEMME DE CHAMBRE' AND e.POSTE <> 'Femme de chambre')
              OR (u.ROLE <> 'FEMME DE CHAMBRE' AND e.POSTE = 'Femme de chambre'))

  -- ---------------- E. Nettoyages ---------------------------------------
  UNION ALL
  SELECT 34, 'Chambres sans nettoyage un jour donne (du 02 au 04/12/2026)', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n
            FROM CHAMBRE c,
                 (SELECT DATE '2026-12-02' + LEVEL - 1 AS jour FROM DUAL CONNECT BY LEVEL <= 3) d
           WHERE c.ACTIF = 'O'
             AND NOT EXISTS (SELECT 1 FROM NETTOYAGE nt
                              WHERE nt.NumChambre = c.NumChambre AND nt.DATE_NETTOYAGE = d.jour))
  UNION ALL
  SELECT 35, 'Nettoyages affectes a un employe inactif ou non femme de chambre', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n
            FROM NETTOYAGE nt JOIN EMPLOYE e ON e.IdEmploye = nt.IdEmploye
           WHERE e.STATUT <> 'ACTIF' OR e.POSTE <> 'Femme de chambre')
  UNION ALL
  SELECT 36, 'Employes avec plus de 5 chambres par demi-journee', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n
            FROM (SELECT IdEmploye, DATE_NETTOYAGE, DEMI_JOURNEE
                    FROM NETTOYAGE
                   WHERE EtatNet <> 'ANNULE'
                   GROUP BY IdEmploye, DATE_NETTOYAGE, DEMI_JOURNEE
                  HAVING COUNT(*) > 5))
  UNION ALL
  SELECT 37, 'Second nettoyage du jour sans observation (raison)', '= 0', TO_CHAR(n),
         CASE WHEN n = 0 THEN 'OK' ELSE 'ERREUR' END
    FROM (SELECT COUNT(*) n FROM NETTOYAGE
           WHERE NOMBRE_NETTOYAGES > 1 AND OBSERVATION IS NULL)
)
SELECT no, test, attendu, trouve, resultat FROM v
UNION ALL
SELECT 999, '>>> BILAN : nombre de tests en ERREUR', '= 0',
       TO_CHAR(COUNT(CASE WHEN resultat = 'ERREUR' THEN 1 END)),
       CASE WHEN COUNT(CASE WHEN resultat = 'ERREUR' THEN 1 END) = 0 THEN 'OK' ELSE 'ERREUR' END
  FROM v
ORDER BY 1;

-- ---------------------------------------------------------------------
-- Synthese informative (pour le rapport)
-- ---------------------------------------------------------------------
SELECT 'RESERVATION' AS table_nom, STATUT AS detail, COUNT(*) AS nb FROM RESERVATION GROUP BY STATUT
UNION ALL
SELECT 'CHAMBRE', STATUT, COUNT(*) FROM CHAMBRE GROUP BY STATUT
UNION ALL
SELECT 'NETTOYAGE', EtatNet, COUNT(*) FROM NETTOYAGE GROUP BY EtatNet
UNION ALL
SELECT 'UTILISATEUR', ROLE, COUNT(*) FROM UTILISATEUR GROUP BY ROLE
ORDER BY 1, 2;
