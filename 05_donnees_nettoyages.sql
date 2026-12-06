-- =====================================================================
-- PROJET SGBD 2026-2027 : GESTION DES RESERVATIONS D'HOTEL
-- Script 05 : donnees NETTOYAGE (45 lignes : 15 chambres x 3 jours)
-- A executer avec la connexion HOTEL, en mode script (F5), une seule fois,
-- AVANT la creation des triggers.
-- ---------------------------------------------------------------------
-- Regles respectees :
--   * chaque chambre est nettoyee au moins une fois par jour (02, 03 et 04/12)
--   * seules les femmes de chambre ACTIF sont affectees
--   * au plus 5 chambres par employe et par demi-journee
--   * jours passes : TERMINER ; aujourd'hui (04/12) : TERMINER, ENCOURS
--     et PROGRAMMER selon l'avancement
--   * 2 nettoyages ont un second passage (NOMBRE_NETTOYAGES = 2) avec
--     la raison dans OBSERVATION
-- =====================================================================
SET DEFINE OFF;
SET SERVEROUTPUT ON;

DECLARE
  TYPE t_emp IS TABLE OF EMPLOYE.IdEmploye%TYPE INDEX BY PLS_INTEGER;
  v_emp  t_emp;
  v_nb   PLS_INTEGER;
  v_id   EMPLOYE.IdEmploye%TYPE;
  v_idx  PLS_INTEGER;
  v_date DATE;
  v_demi VARCHAR2(12);
  v_etat VARCHAR2(20);
  v_total PLS_INTEGER := 0;
BEGIN
  -- Femmes de chambre actives, dans l'ordre de leur identifiant
  FOR e IN (SELECT IdEmploye FROM EMPLOYE
            WHERE POSTE = 'Femme de chambre' AND STATUT = 'ACTIF'
            ORDER BY IdEmploye) LOOP
    v_emp(v_emp.COUNT) := e.IdEmploye;
  END LOOP;
  v_nb := v_emp.COUNT;
  IF v_nb = 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'Aucune femme de chambre active : verifier le script 03.');
  END IF;

  -- 3 jours : 02/12, 03/12 et 04/12/2026 (aujourd'hui)
  FOR d IN 0 .. 2 LOOP
    v_date := DATE '2026-12-02' + d;
    v_idx  := 0;
    FOR c IN (SELECT NumChambre FROM CHAMBRE WHERE ACTIF = 'O' ORDER BY NumChambre) LOOP
      v_demi := CASE WHEN v_idx < 8 THEN 'MATIN' ELSE 'APRES_MIDI' END;
      v_etat := CASE WHEN d < 2     THEN 'TERMINER'
                     WHEN v_idx < 4 THEN 'TERMINER'
                     WHEN v_idx < 8 THEN 'ENCOURS'
                     ELSE 'PROGRAMMER' END;
      v_id := v_emp(MOD(v_idx + d, v_nb));
      INSERT INTO NETTOYAGE (NumChambre, DATE_NETTOYAGE, IdEmploye, DEMI_JOURNEE,
                             NOMBRE_NETTOYAGES, OBSERVATION, EtatNet)
      VALUES (c.NumChambre, v_date, v_id, v_demi,
              1, NULL, v_etat);
      v_idx   := v_idx + 1;
      v_total := v_total + 1;
    END LOOP;
  END LOOP;

  -- Seconds passages le meme jour (la raison est obligatoire)
  UPDATE NETTOYAGE
     SET NOMBRE_NETTOYAGES = 2,
         OBSERVATION = 'Deuxieme passage : demande du client apres un incident'
   WHERE NumChambre = '102' AND DATE_NETTOYAGE = DATE '2026-12-03';

  UPDATE NETTOYAGE
     SET NOMBRE_NETTOYAGES = 2,
         OBSERVATION = 'Deuxieme passage : preparation avant l''arrivee du client'
   WHERE NumChambre = '301' AND DATE_NETTOYAGE = DATE '2026-12-02';

  DBMS_OUTPUT.PUT_LINE(v_total || ' lignes de nettoyage inserees.');
  COMMIT;
END;
/

-- ---------------------------------------------------------------------
-- Verification
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS nb_nettoyages FROM NETTOYAGE;
SELECT DATE_NETTOYAGE, EtatNet, COUNT(*) AS nb
FROM NETTOYAGE
GROUP BY DATE_NETTOYAGE, EtatNet
ORDER BY DATE_NETTOYAGE, EtatNet;
SELECT IdEmploye, DATE_NETTOYAGE, DEMI_JOURNEE, COUNT(*) AS nb_chambres
FROM NETTOYAGE
GROUP BY IdEmploye, DATE_NETTOYAGE, DEMI_JOURNEE
HAVING COUNT(*) > 5;