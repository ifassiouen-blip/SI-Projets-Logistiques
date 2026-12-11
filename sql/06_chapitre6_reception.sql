-- =====================================================================
-- Chapitre 6 : de la base à l'application, SQL et Access
-- Base de la réception (MLD du chapitre 5, section 5.3) et requêtes du chapitre.
-- SQL standard, testé sous PostgreSQL. Données fictives.
-- Les noms d'employés, d'emplacements et l'observation sont ajoutés pour
-- rendre la base complète ; ils ne figurent pas dans le livre.
-- =====================================================================

-- 6.1 Créer les tables (d'abord les tables sans clé étrangère)
CREATE TABLE FOURNISSEUR (
  CodeFour   VARCHAR(4)  PRIMARY KEY,
  RaisonSoc  VARCHAR(40) NOT NULL,
  VilleFour  VARCHAR(30)
);

CREATE TABLE EMPLOYE (
  Matricule  VARCHAR(6)  PRIMARY KEY,
  NomEmp     VARCHAR(40) NOT NULL
);

CREATE TABLE ARTICLE (
  RefArt       VARCHAR(6)  PRIMARY KEY,
  Designation  VARCHAR(40) NOT NULL
);

CREATE TABLE EMPLACEMENT (
  CodeEmpl  VARCHAR(7) PRIMARY KEY,
  Zone      VARCHAR(10)
);

CREATE TABLE COMMANDE_ACHAT (
  NumCA     VARCHAR(12) PRIMARY KEY,
  DateCA    DATE       NOT NULL,
  CodeFour  VARCHAR(4) NOT NULL REFERENCES FOURNISSEUR(CodeFour)
);

CREATE TABLE RECEPTION (
  NumBR        VARCHAR(12) PRIMARY KEY,
  DateBR       DATE        NOT NULL,
  Observation  VARCHAR(200),
  NumCA        VARCHAR(12) NOT NULL REFERENCES COMMANDE_ACHAT(NumCA),
  Matricule    VARCHAR(6)  NOT NULL REFERENCES EMPLOYE(Matricule)
);

CREATE TABLE COMMANDER (
  NumCA    VARCHAR(12) REFERENCES COMMANDE_ACHAT(NumCA),
  RefArt   VARCHAR(6)  REFERENCES ARTICLE(RefArt),
  QteCdee  INTEGER     NOT NULL CHECK (QteCdee > 0),
  PRIMARY KEY (NumCA, RefArt)
);

CREATE TABLE RANGER (
  NumBR     VARCHAR(12) REFERENCES RECEPTION(NumBR),
  RefArt    VARCHAR(6)  REFERENCES ARTICLE(RefArt),
  QteRecue  INTEGER     NOT NULL CHECK (QteRecue >= 0),
  CodeEmpl  VARCHAR(7)  NOT NULL REFERENCES EMPLACEMENT(CodeEmpl),
  PRIMARY KEY (NumBR, RefArt)
);

-- 6.2 Remplir et corriger
INSERT INTO ARTICLE (RefArt, Designation)
VALUES ('A1050', 'Carton 40x30x30');

UPDATE ARTICLE SET Designation = 'Carton double 40x30x30'
WHERE RefArt = 'A1050';

DELETE FROM ARTICLE WHERE RefArt = 'A1050';

-- La petite base d'essai du chapitre
INSERT INTO FOURNISSEUR VALUES
  ('F012', 'Cartonnerie du Nord', 'Ville A'),
  ('F020', 'Palettes Services',   'Ville B'),
  ('F031', 'Adhésifs Pro',        'Ville C');

INSERT INTO EMPLOYE VALUES ('M01', 'Magasinier 1'), ('M02', 'Magasinier 2');

INSERT INTO ARTICLE VALUES
  ('A1050', 'Carton 40x30x30'),
  ('A2210', 'Film étirable'),
  ('A3001', 'Palette Europe'),
  ('A4400', 'Colle 5 L');

INSERT INTO EMPLACEMENT VALUES
  ('B-02-03', 'B'), ('B-02-04', 'B'), ('C-01-01', 'C'), ('D-01-01', 'D');

INSERT INTO COMMANDE_ACHAT VALUES
  ('CA-501', '2026-09-28', 'F012'),
  ('CA-502', '2026-09-30', 'F020'),
  ('CA-503', '2026-10-02', 'F012'),
  ('CA-504', '2026-10-05', 'F020');

INSERT INTO COMMANDER VALUES
  ('CA-501', 'A1050', 600),
  ('CA-501', 'A2210', 100),
  ('CA-502', 'A3001', 200),
  ('CA-503', 'A1050', 300);

INSERT INTO RECEPTION VALUES
  ('BR-0457', '2026-10-06', NULL,                      'CA-501', 'M01'),
  ('BR-0458', '2026-10-09', '20 films non commandés',  'CA-502', 'M02'),
  ('BR-0461', '2026-10-10', NULL,                      'CA-501', 'M01');

INSERT INTO RANGER VALUES
  ('BR-0457', 'A1050', 480, 'B-02-03'),
  ('BR-0457', 'A2210', 100, 'C-01-01'),
  ('BR-0458', 'A3001', 200, 'D-01-01'),
  ('BR-0458', 'A2210',  20, 'C-01-01'),
  ('BR-0461', 'A1050', 100, 'B-02-04');

-- 6.3 Choisir des lignes : les réceptions d'octobre
SELECT NumBR, DateBR
FROM RECEPTION
WHERE DateBR >= '2026-10-01' AND DateBR < '2026-11-01'
ORDER BY DateBR;

-- Quel fournisseur a livré le bon BR-0457 ? (attendu : F012)
SELECT R.NumBR, F.RaisonSoc
FROM RECEPTION R
  JOIN COMMANDE_ACHAT C ON C.NumCA = R.NumCA
  JOIN FOURNISSEUR F    ON F.CodeFour = C.CodeFour
WHERE R.NumBR = 'BR-0457';

-- Total reçu par article, la colle comprise (attendu : 580, 120, 200, 0)
SELECT A.RefArt, A.Designation,
       COALESCE(SUM(G.QteRecue), 0) AS TotalRecu
FROM ARTICLE A
  LEFT JOIN RANGER G ON G.RefArt = A.RefArt
GROUP BY A.RefArt, A.Designation
ORDER BY A.RefArt;

-- Les commandes sans aucune ligne (attendu : CA-504)
SELECT C.NumCA
FROM COMMANDE_ACHAT C
WHERE NOT EXISTS (SELECT * FROM COMMANDER L
                  WHERE L.NumCA = C.NumCA);

-- Les articles reçus sans avoir été commandés (attendu : 20 A2210 sur BR-0458)
SELECT G.NumBR, G.RefArt, G.QteRecue
FROM RANGER G
  JOIN RECEPTION R ON R.NumBR = G.NumBR
WHERE NOT EXISTS (SELECT * FROM COMMANDER L
                  WHERE L.NumCA = R.NumCA
                    AND L.RefArt = G.RefArt);

-- 6.4 FAUX : le double comptage (A1050 reçu 1 160 au lieu de 580)
SELECT L.RefArt, SUM(L.QteCdee) AS Cde, SUM(G.QteRecue) AS Recu
FROM COMMANDER L
  JOIN RANGER G ON G.RefArt = L.RefArt
GROUP BY L.RefArt
ORDER BY L.RefArt;

-- 6.4 JUSTE : totaliser d'abord, joindre ensuite (attendu : 320, -20, 0)
SELECT X.RefArt, X.Cde, COALESCE(Y.Recu, 0) AS Recu,
       X.Cde - COALESCE(Y.Recu, 0) AS Reste
FROM (SELECT RefArt, SUM(QteCdee) AS Cde
      FROM COMMANDER GROUP BY RefArt) X
  LEFT JOIN
     (SELECT RefArt, SUM(QteRecue) AS Recu
      FROM RANGER GROUP BY RefArt) Y
  ON Y.RefArt = X.RefArt
ORDER BY X.RefArt;

-- Exercice 6.1, question 1 : désignation commençant par « Carton »
SELECT RefArt, Designation FROM ARTICLE
WHERE Designation LIKE 'Carton%';

-- Exercice 6.1, question 2 : réceptions sans observation
SELECT NumBR FROM RECEPTION WHERE Observation IS NULL;

-- Exercice 6.1, question 3 : articles jamais commandés (attendu : A4400)
SELECT A.RefArt FROM ARTICLE A
WHERE NOT EXISTS (SELECT * FROM COMMANDER L
                  WHERE L.RefArt = A.RefArt);

-- Exercice 6.1, question 4 : réceptions par fournisseur (attendu : 2, 1, 0)
SELECT F.CodeFour, F.RaisonSoc, COUNT(R.NumBR) AS NbRec
FROM FOURNISSEUR F
  LEFT JOIN COMMANDE_ACHAT C ON C.CodeFour = F.CodeFour
  LEFT JOIN RECEPTION R      ON R.NumCA = C.NumCA
GROUP BY F.CodeFour, F.RaisonSoc
ORDER BY F.CodeFour;

-- Exercice 6.2, requête malade 1 : produit cartésien (attendu : 12 lignes)
SELECT R.NumBR, C.CodeFour FROM RECEPTION R, COMMANDE_ACHAT C;

-- Exercice 6.2, requête malade 3 : « = NULL » ne trouve rien (attendu : 0 ligne)
SELECT NumBR FROM RECEPTION WHERE Observation = NULL;

-- Exercice 6.2, requête malade 4 : le WHERE annule le LEFT JOIN, la colle disparaît
SELECT A.RefArt, G.QteRecue
FROM ARTICLE A LEFT JOIN RANGER G ON G.RefArt = A.RefArt
WHERE G.QteRecue > 50;

-- Exercice 6.2, requête 4 corrigée : la condition dans la jointure
SELECT A.RefArt, G.QteRecue
FROM ARTICLE A LEFT JOIN RANGER G
  ON G.RefArt = A.RefArt AND G.QteRecue > 50;
