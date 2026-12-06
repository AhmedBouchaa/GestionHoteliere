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