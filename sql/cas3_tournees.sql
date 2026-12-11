-- =====================================================================
-- Cas 3 : tournées de livraison (TMS).
-- MLD de l'étape 4 et requêtes du corrigé. La tournée TR-2026-3307 vient
-- du livre ; la tournée TR-2026-3310, le chauffeur C021 et le véhicule
-- SR-1120 sont ajoutés pour tester les contrôles. HeurePrev et HeureReelle
-- sont des date-heures, comme le demande le corrigé. Données fictives.
-- =====================================================================

CREATE TABLE CATEGORIE (
  CodeCat  VARCHAR(3)  PRIMARY KEY,
  LibCat   VARCHAR(40)
);

CREATE TABLE VEHICULE (
  Immat        VARCHAR(10) PRIMARY KEY,
  TypeVeh      VARCHAR(30),
  CapacitePal  INTEGER     CHECK (CapacitePal > 0),
  DateCT       DATE,
  CodeCat      VARCHAR(3)  NOT NULL REFERENCES CATEGORIE(CodeCat)
);

CREATE TABLE CHAUFFEUR (
  CodeChauff  VARCHAR(5)  PRIMARY KEY,
  NomChauff   VARCHAR(30)
);

CREATE TABLE POSSEDER (
  CodeChauff  VARCHAR(5) REFERENCES CHAUFFEUR(CodeChauff),
  CodeCat     VARCHAR(3) REFERENCES CATEGORIE(CodeCat),
  PRIMARY KEY (CodeChauff, CodeCat)
);

CREATE TABLE TOURNEE (
  NumTournee   VARCHAR(12) PRIMARY KEY,
  DateTournee  DATE        NOT NULL,
  HeureDepart  TIME,
  HeureRetour  TIME,
  Km           INTEGER     CHECK (Km >= 0),
  Immat        VARCHAR(10) NOT NULL REFERENCES VEHICULE(Immat),
  CodeChauff   VARCHAR(5)  NOT NULL REFERENCES CHAUFFEUR(CodeChauff)
);

CREATE TABLE CLIENT (
  CodeClient  VARCHAR(6)  PRIMARY KEY,
  RaisonSoc   VARCHAR(40) NOT NULL,
  Adresse     VARCHAR(60),
  Ville       VARCHAR(30)
);

CREATE TABLE DESSERVIR (
  NumTournee   VARCHAR(12) REFERENCES TOURNEE(NumTournee),
  CodeClient   VARCHAR(6)  REFERENCES CLIENT(CodeClient),
  Ordre        INTEGER     NOT NULL CHECK (Ordre > 0),
  HeurePrev    TIMESTAMP,
  HeureReelle  TIMESTAMP,
  NbColis      INTEGER     CHECK (NbColis >= 0),
  PRIMARY KEY (NumTournee, CodeClient),
  UNIQUE (NumTournee, Ordre)
);

INSERT INTO CATEGORIE VALUES
  ('B',  'Véhicule léger'),
  ('C',  'Poids lourd porteur'),
  ('CE', 'Ensemble articulé');

INSERT INTO VEHICULE VALUES
  ('PL-4587', 'Porteur 19 t',   16, '2026-03-12', 'C'),
  ('SR-1120', 'Semi-remorque',  33, '2026-05-02', 'CE');

INSERT INTO CHAUFFEUR VALUES
  ('C017', 'Chauffeur 17'), ('C019', 'Chauffeur 19'), ('C021', 'Chauffeur 21');

INSERT INTO POSSEDER VALUES
  ('C017', 'B'), ('C017', 'C'),
  ('C019', 'B');                                     -- C021 n'a encore aucune catégorie

INSERT INTO TOURNEE VALUES
  ('TR-2026-3307', '2026-10-14', '06:30', '13:10', 118, 'PL-4587', 'C017'),
  ('TR-2026-3310', '2026-10-15', '06:00', NULL,    NULL, 'SR-1120', 'C019');

INSERT INTO CLIENT VALUES
  ('CL0142', 'Mécanique du Lac',   NULL, 'Valmont'),
  ('CL0087', 'Pièces Express',     NULL, 'Rivebelle'),
  ('CL0311', 'Agro Littoral',      NULL, 'Port-Clair'),
  ('CL0205', 'Industrie du Parc',  NULL, 'Bourg-Neuf');

INSERT INTO DESSERVIR VALUES
  ('TR-2026-3307', 'CL0142', 1, '2026-10-14 07:15', '2026-10-14 07:12', 24),
  ('TR-2026-3307', 'CL0087', 2, '2026-10-14 08:00', '2026-10-14 08:41', 12),
  ('TR-2026-3307', 'CL0311', 3, '2026-10-14 09:10', '2026-10-14 09:35', 40),
  ('TR-2026-3307', 'CL0205', 4, '2026-10-14 11:00', '2026-10-14 11:06', 18);
  -- TR-2026-3310 n'a encore aucun arrêt

-- Arrêts de la tournée dans l'ordre de passage
SELECT D.Ordre, C.CodeClient, C.RaisonSoc, C.Ville, D.HeurePrev, D.NbColis
FROM DESSERVIR D
JOIN CLIENT C ON C.CodeClient = D.CodeClient
WHERE D.NumTournee = 'TR-2026-3307'
ORDER BY D.Ordre;

-- Colis livrés par client en octobre 2026 (arrêts réalisés seulement)
SELECT C.CodeClient, C.RaisonSoc, SUM(D.NbColis) AS TotalColis
FROM CLIENT C
JOIN DESSERVIR D ON D.CodeClient = C.CodeClient
JOIN TOURNEE T ON T.NumTournee = D.NumTournee
WHERE T.DateTournee >= '2026-10-01' AND T.DateTournee < '2026-11-01'
  AND D.HeureReelle IS NOT NULL
GROUP BY C.CodeClient, C.RaisonSoc
ORDER BY C.CodeClient;

-- Arrêts livrés avec plus de 30 minutes de retard (attendu : l'arrêt 2 seul, 41 minutes)
SELECT D.NumTournee, D.CodeClient, D.HeurePrev, D.HeureReelle
FROM DESSERVIR D
WHERE D.HeureReelle > D.HeurePrev + INTERVAL '30' MINUTE;

-- Contrôle RG7 : chauffeur sans la catégorie exigée (attendu : TR-2026-3310, C019, CE)
SELECT T.NumTournee, T.CodeChauff, V.Immat, V.CodeCat
FROM TOURNEE T
JOIN VEHICULE V ON V.Immat = T.Immat
WHERE NOT EXISTS (
  SELECT 1 FROM POSSEDER P
  WHERE P.CodeChauff = T.CodeChauff AND P.CodeCat = V.CodeCat
);

-- Contrôle des minimums : tournée sans arrêt, chauffeur sans catégorie
SELECT 'TOURNEE' AS Objet, T.NumTournee AS Code FROM TOURNEE T
WHERE NOT EXISTS (SELECT 1 FROM DESSERVIR D WHERE D.NumTournee = T.NumTournee)
UNION ALL
SELECT 'CHAUFFEUR', H.CodeChauff FROM CHAUFFEUR H
WHERE NOT EXISTS (SELECT 1 FROM POSSEDER P WHERE P.CodeChauff = H.CodeChauff);
