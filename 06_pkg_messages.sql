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