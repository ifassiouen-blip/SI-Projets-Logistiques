-- =====================================================================
-- Cas 7 : nomenclature et calcul des besoins (MRP).
-- MLD de l'étape 4 et requêtes du corrigé. Nomenclature, plan directeur
-- et stock de TU-25 viennent du livre ; fournisseurs, désignations et
-- délais sont ajoutés. Les anomalies de la fin servent à tester la
-- requête de contrôle. Données fictives.
-- =====================================================================

CREATE TABLE FOURNISSEUR (
  CodeFour  VARCHAR(4)  PRIMARY KEY,
  NomFour   VARCHAR(40)
);

CREATE TABLE ARTICLE (
  RefArt       VARCHAR(6)  PRIMARY KEY,
  Designation  VARCHAR(40),
  TypeArt      VARCHAR(12) NOT NULL CHECK (TypeArt IN ('produit fini', 'semi-fini', 'acheté')),
  Unite        VARCHAR(10),
  StockDispo   INTEGER     NOT NULL DEFAULT 0 CHECK (StockDispo >= 0),
  DelaiObt     INTEGER     CHECK (DelaiObt >= 0),
  CodeFour     VARCHAR(4)  REFERENCES FOURNISSEUR(CodeFour),
  CHECK ((TypeArt = 'acheté' AND CodeFour IS NOT NULL)
      OR (TypeArt <> 'acheté' AND CodeFour IS NULL))
);

CREATE TABLE NOMENCLATURE (
  RefCompose    VARCHAR(6)   REFERENCES ARTICLE(RefArt),
  RefComposant  VARCHAR(6)   REFERENCES ARTICLE(RefArt),
  QteLien       DECIMAL(5,2) NOT NULL CHECK (QteLien > 0),
  PRIMARY KEY (RefCompose, RefComposant),
  CHECK (RefCompose <> RefComposant)
);

CREATE TABLE SEMAINE (
  NumSem     CHAR(8) PRIMARY KEY,
  DateDebut  DATE    NOT NULL
);

CREATE TABLE PREVOIR (
  RefArt    VARCHAR(6) REFERENCES ARTICLE(RefArt),
  NumSem    CHAR(8)    REFERENCES SEMAINE(NumSem),
  QteBrute  INTEGER    NOT NULL CHECK (QteBrute >= 0),
  PRIMARY KEY (RefArt, NumSem)
);

INSERT INTO FOURNISSEUR VALUES ('F01', 'Tubes et profilés'), ('F02', 'Roulements Express');

INSERT INTO ARTICLE VALUES
  ('CH-50', 'Chariot de manutention', 'produit fini', 'pièce',   0, 1, NULL),
  ('PL-10', 'Plateau',                'semi-fini',    'pièce',   0, 1, NULL),
  ('RO-16', 'Roue 160 mm',            'semi-fini',    'pièce',   0, 1, NULL),
  ('PO-01', 'Poignée',                'semi-fini',    'pièce',   0, 1, NULL),
  ('TO-3',  'Tôle 3 mm',              'acheté',       'pièce',   0, 2, 'F01'),
  ('TU-25', 'Tube 25 mm',             'acheté',       'pièce', 300, 2, 'F01'),
  ('JA-16', 'Jante 160 mm',           'acheté',       'pièce',   0, 2, 'F02'),
  ('RL-6',  'Roulement',              'acheté',       'pièce',   0, 2, 'F02');

INSERT INTO NOMENCLATURE VALUES
  ('CH-50', 'PL-10', 1), ('CH-50', 'RO-16', 4), ('CH-50', 'PO-01', 1),
  ('PL-10', 'TO-3',  1), ('PL-10', 'TU-25', 4),
  ('RO-16', 'JA-16', 1), ('RO-16', 'RL-6',  2),
  ('PO-01', 'TU-25', 2);

INSERT INTO SEMAINE VALUES
  ('2026-S44', '2026-10-26'), ('2026-S45', '2026-11-02'),
  ('2026-S46', '2026-11-09'), ('2026-S47', '2026-11-16');

INSERT INTO PREVOIR VALUES
  ('CH-50', '2026-S44', 120), ('CH-50', '2026-S45', 150),
  ('CH-50', '2026-S46',  90), ('CH-50', '2026-S47', 140);

-- Composants directs de CH-50
SELECT N.RefComposant, A.Designation, N.QteLien
FROM NOMENCLATURE N
JOIN ARTICLE A ON A.RefArt = N.RefComposant
WHERE N.RefCompose = 'CH-50';

-- Besoin brut en RO-16 pour la semaine 45 (150 x 4 = 600)
SELECT P.QteBrute * N.QteLien AS BesoinRO16
FROM PREVOIR P
JOIN NOMENCLATURE N ON N.RefCompose = P.RefArt
WHERE P.RefArt = 'CH-50' AND P.NumSem = '2026-S45'
  AND N.RefComposant = 'RO-16';

-- Bonus : éclatement complet de CH-50 (attendu : JA-16 4, PL-10 1, PO-01 1, RL-6 8, RO-16 4, TO-3 1, TU-25 6)
WITH RECURSIVE ECLATE (RefComposant, Niveau, QteParChariot) AS (
  SELECT RefComposant, 1, CAST(QteLien AS DECIMAL(12,2))
  FROM NOMENCLATURE
  WHERE RefCompose = 'CH-50'
  UNION ALL
  SELECT N.RefComposant, E.Niveau + 1,
         CAST(E.QteParChariot * N.QteLien AS DECIMAL(12,2))
  FROM ECLATE E
  JOIN NOMENCLATURE N ON N.RefCompose = E.RefComposant
)
SELECT RefComposant, SUM(QteParChariot) AS QteTotaleParChariot
FROM ECLATE
GROUP BY RefComposant
ORDER BY RefComposant;

-- Complément du dépôt (absent du livre) : besoin net en TU-25 de l'étape 6
-- (attendu : 420, 900, 540, 840). Le stock sert une seule fois, au début.
WITH BRUT AS (
  SELECT P.NumSem, P.QteBrute * 6 AS BesoinBrut     -- 6 tubes par chariot (éclatement)
  FROM PREVOIR P WHERE P.RefArt = 'CH-50'
), CUMUL AS (
  SELECT NumSem, BesoinBrut,
         SUM(BesoinBrut) OVER (ORDER BY NumSem) AS Cumul
  FROM BRUT
)
SELECT C.NumSem, C.BesoinBrut,
       GREATEST(0, C.Cumul - A.StockDispo)
       - GREATEST(0, C.Cumul - C.BesoinBrut - A.StockDispo) AS BesoinNet
FROM CUMUL C CROSS JOIN ARTICLE A
WHERE A.RefArt = 'TU-25'
ORDER BY C.NumSem;

-- Quatre anomalies ajoutées pour tester la requête de contrôle :
-- une boucle CH-50 -> PL-10 -> CH-50, un acheté avec nomenclature,
-- un semi-fini sans nomenclature, une prévision sur un semi-fini.
INSERT INTO NOMENCLATURE VALUES ('PL-10', 'CH-50', 1);
INSERT INTO NOMENCLATURE VALUES ('JA-16', 'RL-6', 1);
INSERT INTO ARTICLE VALUES ('CA-02', 'Cadre', 'semi-fini', 'pièce', 0, 1, NULL);
INSERT INTO PREVOIR VALUES ('PL-10', '2026-S44', 10);

-- Requête de contrôle (attendu : 5 lignes, dont 2 pour la boucle)
WITH RECURSIVE DESCENDANCE (RefAncetre, RefDescendant) AS (
  SELECT RefCompose, RefComposant FROM NOMENCLATURE
  UNION
  SELECT D.RefAncetre, N.RefComposant
  FROM DESCENDANCE D
  JOIN NOMENCLATURE N ON N.RefCompose = D.RefDescendant
)
SELECT RefAncetre AS RefArt, 'entre dans sa propre nomenclature' AS Anomalie
FROM DESCENDANCE
WHERE RefAncetre = RefDescendant
UNION ALL
SELECT A.RefArt, 'article acheté avec nomenclature'
FROM ARTICLE A
WHERE A.TypeArt = 'acheté'
  AND EXISTS (SELECT 1 FROM NOMENCLATURE N WHERE N.RefCompose = A.RefArt)
UNION ALL
SELECT A.RefArt, 'article fabriqué sans nomenclature'
FROM ARTICLE A
WHERE A.TypeArt <> 'acheté'
  AND NOT EXISTS (SELECT 1 FROM NOMENCLATURE N WHERE N.RefCompose = A.RefArt)
UNION ALL
SELECT DISTINCT P.RefArt, 'prévu sans être un produit fini'
FROM PREVOIR P
JOIN ARTICLE A ON A.RefArt = P.RefArt
WHERE A.TypeArt <> 'produit fini';
