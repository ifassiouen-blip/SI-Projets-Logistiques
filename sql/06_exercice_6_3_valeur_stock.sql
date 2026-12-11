-- =====================================================================
-- Chapitre 6, exercice 6.3 : la valeur du stock (trois étoiles)
-- Tables propres à l'exercice. Données du livre.
-- =====================================================================

CREATE TABLE ARTICLE (
  RefArt   VARCHAR(6) PRIMARY KEY,
  CodeFam  VARCHAR(3) NOT NULL
);

CREATE TABLE STOCKER (
  RefArt    VARCHAR(6) REFERENCES ARTICLE(RefArt),
  CodeEmpl  VARCHAR(7),
  Qte       INTEGER NOT NULL,
  PRIMARY KEY (RefArt, CodeEmpl)
);

CREATE TABLE FOURNIR (
  RefArt    VARCHAR(6) REFERENCES ARTICLE(RefArt),
  CodeFour  VARCHAR(4),
  PrixAch   DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (RefArt, CodeFour)
);

INSERT INTO ARTICLE VALUES
  ('A1050', 'EMB'), ('A2210', 'EMB'), ('A3001', 'PAL'), ('A4400', 'COL');

INSERT INTO STOCKER VALUES
  ('A1050', 'B-02-03', 400), ('A1050', 'B-02-04', 80),
  ('A2210', 'C-01-01', 40),  ('A4400', 'D-01-01', 12);

INSERT INTO FOURNIR VALUES
  ('A1050', 'F012', 3.60), ('A1050', 'F020', 3.90),
  ('A2210', 'F012', 45.00), ('A3001', 'F020', 11.00);

-- Question 2 : la requête de l'étudiant (EMB attendu à 5 400, faux)
SELECT A.CodeFam, SUM(S.Qte * F.PrixAch) AS Valeur
FROM STOCKER S
  JOIN ARTICLE A ON A.RefArt = S.RefArt
  JOIN FOURNIR F ON F.RefArt = S.RefArt
GROUP BY A.CodeFam
ORDER BY A.CodeFam;

-- Question 3 : la bonne requête (EMB attendu à 3 528, COL sans prix)
SELECT A.CodeFam, SUM(S.Qte * P.PrixMin) AS Valeur,
       SUM(CASE WHEN P.PrixMin IS NULL THEN 1 ELSE 0 END) AS SansPrix
FROM STOCKER S
  JOIN ARTICLE A ON A.RefArt = S.RefArt
  LEFT JOIN (SELECT RefArt, MIN(PrixAch) AS PrixMin
             FROM FOURNIR GROUP BY RefArt) P
    ON P.RefArt = S.RefArt
GROUP BY A.CodeFam
ORDER BY A.CodeFam;
