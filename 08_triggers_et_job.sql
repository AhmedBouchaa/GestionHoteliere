-- SQLBook: Code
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
      UPDATE CHAMBRE SET STATUT = 'DISPONIBLE'
       WHERE NumChambre = :OLD.NumChambre AND STATUT = 'OCCUPEE';

    ELSIF v_old_en_cours AND :NEW.STATUT = 'CONFIRMEE'
          AND (NOT v_new_en_cours OR :OLD.NumChambre <> :NEW.NumChambre) THEN
      UPDATE CHAMBRE SET STATUT = 'DISPONIBLE'
       WHERE NumChambre = :OLD.NumChambre AND STATUT = 'OCCUPEE';
    END IF;
  END IF;

  IF v_new_en_cours THEN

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
    INSERT INTO MOUVEMENTS_RESERVATION
           (IdMvt, DATE_MVT, TypeMvt, NumReserv, IdClt, MONTANT_RESERV, DATE_DEB, DATE_FIN)
    VALUES (SEQ_MVT_RESERV.NEXTVAL, SYSDATE, 'MODIFICATION', :OLD.NumReserv, :OLD.IdClt,
            :OLD.MONTANT_RESERV, :OLD.DATE_ARRIVEE, :OLD.DATE_DEPART);

  ELSIF :OLD.DATE_ARRIVEE <> :NEW.DATE_ARRIVEE OR :OLD.DATE_DEPART <> :NEW.DATE_DEPART THEN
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