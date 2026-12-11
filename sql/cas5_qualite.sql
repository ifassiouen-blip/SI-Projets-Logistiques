-- =====================================================================
-- Cas 5 : contrôle qualité et non-conformités.
-- MLD de l'étape 4 et requêtes du corrigé. Le contrôle CQ-2026-0093
-- vient du livre ; les autres lots et contrôles sont ajoutés pour tester
-- les requêtes et la requête de contrôle. Données fictives.
-- =====================================================================

CREATE TABLE PRODUIT (
  CodeProd     VARCHAR(8)  PRIMARY KEY,
  Designation  VARCHAR(40),
  Norme        VARCHAR(20)
);

CREATE TABLE LIGNE_PROD (
  CodeLigne  VARCHAR(4)  PRIMARY KEY,
  LibLigne   VARCHAR(30),
  Atelier    VARCHAR(20)
);

CREATE TABLE LOT (
  NumLot     VARCHAR(12) PRIMARY KEY,
  DateFab    DATE        NOT NULL,
  QteLot     INTEGER     NOT NULL CHECK (QteLot > 0),
  CodeProd   VARCHAR(8)  NOT NULL REFERENCES PRODUIT(CodeProd),
  CodeLigne  VARCHAR(4)  NOT NULL REFERENCES LIGNE_PROD(CodeLigne)
);

CREATE TABLE CONTROLEUR (
  Matricule  VARCHAR(5)  PRIMARY KEY,
  NomCtrl    VARCHAR(30)
);

CREATE TABLE CONTROLE (
  NumCtrl    VARCHAR(12) PRIMARY KEY,
  DateCtrl   DATE        NOT NULL,
  TailleEch  INTEGER     NOT NULL CHECK (TailleEch > 0),
  Decision   VARCHAR(8)  NOT NULL CHECK (Decision IN ('accepté', 'bloqué', 'rebuté')),
  NumLot     VARCHAR(12) NOT NULL REFERENCES LOT(NumLot),
  Matricule  VARCHAR(5)  NOT NULL REFERENCES CONTROLEUR(Matricule)
);

CREATE TABLE DEFAUT (
  CodeDefaut  VARCHAR(4)  PRIMARY KEY,
  LibDefaut   VARCHAR(40) NOT NULL,
  Gravite     VARCHAR(8)  NOT NULL CHECK (Gravite IN ('mineure', 'majeure', 'critique'))
);

CREATE TABLE CONSTATER (
  NumCtrl     VARCHAR(12) REFERENCES CONTROLE(NumCtrl),
  CodeDefaut  VARCHAR(4)  REFERENCES DEFAUT(CodeDefaut),
  NbOccur     INTEGER     NOT NULL CHECK (NbOccur > 0),
  PRIMARY KEY (NumCtrl, CodeDefaut)
);

INSERT INTO PRODUIT VALUES ('H07V-2.5', 'Câble H07V 2,5 mm²', 'Norme câble');

INSERT INTO LIGNE_PROD VALUES
  ('L1', 'Extrusion 1', 'Extrusion'),
  ('L2', 'Extrusion 2', 'Extrusion'),
  ('L3', 'Extrusion 3', 'Extrusion');

INSERT INTO LOT VALUES
  ('LOT-26-1047', '2026-10-16', 1500, 'H07V-2.5', 'L2'),
  ('LOT-26-1048', '2026-10-16', 2000, 'H07V-2.5', 'L1'),
  ('LOT-26-1052', '2026-10-18', 1000, 'H07V-2.5', 'L3');   -- jamais contrôlé

INSERT INTO CONTROLEUR VALUES ('K02', 'Mme Ouazzani');

INSERT INTO DEFAUT VALUES
  ('D04', 'Diamètre hors tolérance', 'majeure'),
  ('D11', 'Isolant rayé',            'mineure'),
  ('D17', 'Marquage illisible',      'mineure');

INSERT INTO CONTROLE VALUES
  ('CQ-2026-0093', '2026-10-17', 50, 'bloqué', 'LOT-26-1047', 'K02');

INSERT INTO CONSTATER VALUES
  ('CQ-2026-0093', 'D04', 3),
  ('CQ-2026-0093', 'D11', 7),
  ('CQ-2026-0093', 'D17', 2);

-- Pareto des défauts (attendu : D11 58,3 % ; D04 83,3 % ; D17 100,0 %)
SELECT D.CodeDefaut, D.LibDefaut, SUM(C.NbOccur) AS Total,
       ROUND(100.0 * SUM(SUM(C.NbOccur)) OVER (
               ORDER BY SUM(C.NbOccur) DESC, D.CodeDefaut
               ROWS UNBOUNDED PRECEDING)
             / SUM(SUM(C.NbOccur)) OVER (), 1) AS CumulPct
FROM DEFAUT D
JOIN CONSTATER C ON C.CodeDefaut = D.CodeDefaut
GROUP BY D.CodeDefaut, D.LibDefaut
ORDER BY Total DESC, D.CodeDefaut;

-- Contrôles « bloqué » par ligne de production, zéros compris (attendu : L1 0, L2 1, L3 0)
SELECT L.CodeLigne, COUNT(C.NumCtrl) AS NbBloques
FROM LIGNE_PROD L
LEFT JOIN LOT T ON T.CodeLigne = L.CodeLigne
LEFT JOIN CONTROLE C ON C.NumLot = T.NumLot AND C.Decision = 'bloqué'
GROUP BY L.CodeLigne
ORDER BY L.CodeLigne;

-- Lots jamais contrôlés (attendu : LOT-26-1048 et LOT-26-1052)
SELECT T.NumLot, T.DateFab
FROM LOT T
WHERE NOT EXISTS (SELECT 1 FROM CONTROLE C WHERE C.NumLot = T.NumLot)
ORDER BY T.NumLot;

-- Trois contrôles erronés, ajoutés pour tester la requête de contrôle
INSERT INTO CONTROLE VALUES
  ('CQ-2026-0094', '2026-10-17',   50, 'accepté', 'LOT-26-1048', 'K02'),
  ('CQ-2026-0095', '2026-10-15',   50, 'accepté', 'LOT-26-1047', 'K02'),
  ('CQ-2026-0096', '2026-10-19', 1200, 'bloqué',  'LOT-26-1052', 'K02');
INSERT INTO CONSTATER VALUES ('CQ-2026-0094', 'D04', 1);

-- Requête de contrôle (attendu : 0094 défaut grave, 0095 avant fabrication, 0096 échantillon)
SELECT C.NumCtrl, 'accepté malgré un défaut grave' AS Anomalie
FROM CONTROLE C
WHERE C.Decision = 'accepté'
  AND EXISTS (
    SELECT 1 FROM CONSTATER X
    JOIN DEFAUT D ON D.CodeDefaut = X.CodeDefaut
    WHERE X.NumCtrl = C.NumCtrl AND D.Gravite IN ('majeure', 'critique'))
UNION ALL
SELECT C.NumCtrl, 'contrôle antérieur à la fabrication'
FROM CONTROLE C JOIN LOT T ON T.NumLot = C.NumLot
WHERE C.DateCtrl < T.DateFab
UNION ALL
SELECT C.NumCtrl, 'échantillon plus grand que le lot'
FROM CONTROLE C JOIN LOT T ON T.NumLot = C.NumLot
WHERE C.TailleEch > T.QteLot;
