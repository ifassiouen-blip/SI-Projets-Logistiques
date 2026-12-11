-- =====================================================================
-- Projet intégré 1 : l'entrepôt LogiStock, du MCD aux requêtes de pilotage.
-- Les 13 tables du MLD (étape 3), dans l'ordre de création, puis les
-- données des trois fichiers du livre et les requêtes R1 à R7 (étape 5).
-- Le livre ne montre que trois CREATE TABLE ; les dix autres suivent le
-- même modèle. Noms des clients et villes ajoutés. Données fictives.
-- =====================================================================

CREATE TABLE FAMILLE (
  CodeFam  VARCHAR(3)  PRIMARY KEY,
  LibFam   VARCHAR(30) NOT NULL
);

CREATE TABLE ARTICLE (
  RefArt       VARCHAR(6)   PRIMARY KEY,
  Designation  VARCHAR(40)  NOT NULL,
  Unite        VARCHAR(10),
  PoidsU       DECIMAL(8,3) NOT NULL CHECK (PoidsU > 0),
  StockMini    INT          NOT NULL DEFAULT 0 CHECK (StockMini >= 0),
  CodeFam      VARCHAR(3)   NOT NULL,
  FOREIGN KEY (CodeFam) REFERENCES FAMILLE(CodeFam)
);

CREATE TABLE FOURNISSEUR (
  CodeFour   VARCHAR(4)  PRIMARY KEY,
  RaisonSoc  VARCHAR(40) NOT NULL,
  Ville      VARCHAR(30)
);

CREATE TABLE FOURNIR (
  CodeFour  VARCHAR(4),
  RefArt    VARCHAR(6),
  PrixAch   DECIMAL(10,2) NOT NULL CHECK (PrixAch >= 0),
  PRIMARY KEY (CodeFour, RefArt),
  FOREIGN KEY (CodeFour) REFERENCES FOURNISSEUR(CodeFour),
  FOREIGN KEY (RefArt) REFERENCES ARTICLE(RefArt)
);

CREATE TABLE EMPLACEMENT (
  CodeEmpl  VARCHAR(7) PRIMARY KEY,
  Zone      VARCHAR(10),
  ChargeMax INT NOT NULL CHECK (ChargeMax > 0)
);

CREATE TABLE STOCKER (
  RefArt   VARCHAR(6),
  CodeEmpl VARCHAR(7),
  Quantite INT NOT NULL CHECK (Quantite >= 0),
  PRIMARY KEY (RefArt, CodeEmpl),
  FOREIGN KEY (RefArt) REFERENCES ARTICLE(RefArt),
  FOREIGN KEY (CodeEmpl) REFERENCES EMPLACEMENT(CodeEmpl)
);

CREATE TABLE RECEPTION (
  NumRec    VARCHAR(10) PRIMARY KEY,
  DateRec   DATE        NOT NULL,
  CodeFour  VARCHAR(4)  NOT NULL,
  FOREIGN KEY (CodeFour) REFERENCES FOURNISSEUR(CodeFour)
);

CREATE TABLE COMPORTER (
  NumRec    VARCHAR(10),
  RefArt    VARCHAR(6),
  QteRecue  INT NOT NULL CHECK (QteRecue > 0),
  PRIMARY KEY (NumRec, RefArt),
  FOREIGN KEY (NumRec) REFERENCES RECEPTION(NumRec),
  FOREIGN KEY (RefArt) REFERENCES ARTICLE(RefArt)
);

CREATE TABLE CLIENT (
  CodeClient  VARCHAR(6)  PRIMARY KEY,
  NomClient   VARCHAR(40) NOT NULL,
  Ville       VARCHAR(30)
);

CREATE TABLE TRANSPORTEUR (
  CodeTransp  VARCHAR(4)  PRIMARY KEY,
  NomTransp   VARCHAR(40) NOT NULL
);

CREATE TABLE EXPEDITION (
  NumExp      VARCHAR(12) PRIMARY KEY,
  DateExp     DATE        NOT NULL,
  CodeTransp  VARCHAR(4)  NOT NULL,
  FOREIGN KEY (CodeTransp) REFERENCES TRANSPORTEUR(CodeTransp)
);

CREATE TABLE COMMANDE (
  NumCde     VARCHAR(12) PRIMARY KEY,
  DateCde    DATE NOT NULL,
  CodeClient VARCHAR(6) NOT NULL,
  NumExp     VARCHAR(12) NULL,
  FOREIGN KEY (CodeClient) REFERENCES CLIENT(CodeClient),
  FOREIGN KEY (NumExp) REFERENCES EXPEDITION(NumExp)
);

CREATE TABLE CONTENIR (
  NumCde   VARCHAR(12),
  RefArt   VARCHAR(6),
  QteCdee  INT NOT NULL CHECK (QteCdee > 0),
  PRIMARY KEY (NumCde, RefArt),
  FOREIGN KEY (NumCde) REFERENCES COMMANDE(NumCde),
  FOREIGN KEY (RefArt) REFERENCES ARTICLE(RefArt)
);

-- Données des trois fichiers du livre
INSERT INTO FAMILLE VALUES ('EMB', 'Emballage'), ('PIE', 'Pièce'), ('CON', 'Consommable');

INSERT INTO ARTICLE VALUES
  ('A001', 'Carton double cannelure', 'carton',  0.45, 300, 'EMB'),
  ('A002', 'Film étirable',           'rouleau', 2.10,  50, 'EMB'),
  ('A003', 'Roulement 6205',          'pièce',   0.13,  40, 'PIE'),
  ('A004', 'Gants nitrile',           'boîte',   0.60,  20, 'CON');

INSERT INTO FOURNISSEUR VALUES
  ('F01', 'Cartopack', NULL), ('F02', 'Embalia', NULL), ('F03', 'Mecaservice', NULL);

INSERT INTO FOURNIR VALUES
  ('F01', 'A001', 3.60), ('F02', 'A001', 3.85), ('F02', 'A002', 45.00),
  ('F03', 'A003', 28.00), ('F03', 'A004', 62.00);

INSERT INTO EMPLACEMENT VALUES ('B-02-03', 'B', 270), ('A-01-01', 'A', 150), ('C-01-02', 'C', 200);

INSERT INTO STOCKER VALUES ('A001', 'B-02-03', 480), ('A002', 'A-01-01', 40), ('A003', 'A-01-01', 60);

INSERT INTO RECEPTION VALUES
  ('R2026-01', '2026-10-05', 'F01'), ('R2026-02', '2026-10-06', 'F02'), ('R2026-03', '2026-10-07', 'F03');

INSERT INTO COMPORTER VALUES ('R2026-01', 'A001', 680), ('R2026-02', 'A002', 50), ('R2026-03', 'A003', 60);

INSERT INTO CLIENT VALUES ('CL01', 'Client 1', NULL), ('CL02', 'Client 2', NULL);

INSERT INTO TRANSPORTEUR VALUES ('T01', 'Transrapid');

INSERT INTO EXPEDITION VALUES ('X2026-01', '2026-10-13', 'T01');

INSERT INTO COMMANDE VALUES
  ('C2026-01', '2026-10-12', 'CL01', 'X2026-01'),
  ('C2026-02', '2026-10-14', 'CL02', NULL),
  ('C2026-03', '2026-10-15', 'CL01', NULL);

INSERT INTO CONTENIR VALUES
  ('C2026-01', 'A001', 200), ('C2026-01', 'A002', 10),
  ('C2026-02', 'A001', 300), ('C2026-02', 'A003', 20),
  ('C2026-03', 'A001', 250), ('C2026-03', 'A002', 15);

-- R1. Taux de remplissage (attendu : B-02-03 80,0 % ; A-01-01 61,2 % ; C-01-02 0,0 %)
SELECT E.CodeEmpl, E.ChargeMax,
       COALESCE(SUM(S.Quantite * A.PoidsU), 0) AS ChargeKg,
       ROUND(100.0 * COALESCE(SUM(S.Quantite * A.PoidsU), 0) / E.ChargeMax, 1) AS TauxPct
FROM EMPLACEMENT E
LEFT JOIN STOCKER S ON S.CodeEmpl = E.CodeEmpl
LEFT JOIN ARTICLE A ON A.RefArt = S.RefArt
GROUP BY E.CodeEmpl, E.ChargeMax
ORDER BY TauxPct DESC;

-- R2. Commandes en attente (attendu : C2026-02 et C2026-03)
SELECT C.NumCde, C.DateCde, CL.NomClient
FROM COMMANDE C
JOIN CLIENT CL ON CL.CodeClient = C.CodeClient
WHERE C.NumExp IS NULL
ORDER BY C.DateCde;

-- R3. Poids des expéditions (attendu : X2026-01, 111 kg)
SELECT X.NumExp, T.NomTransp, SUM(L.QteCdee * A.PoidsU) AS PoidsKg
FROM EXPEDITION X
JOIN TRANSPORTEUR T ON T.CodeTransp = X.CodeTransp
JOIN COMMANDE C ON C.NumExp = X.NumExp
JOIN CONTENIR L ON L.NumCde = C.NumCde
JOIN ARTICLE A  ON A.RefArt = L.RefArt
GROUP BY X.NumExp, T.NomTransp;

-- R4. Articles sous le minimum (attendu : le film, 40 pour 50 ; les gants, 0 pour 20)
SELECT A.RefArt, A.Designation, A.StockMini,
       COALESCE(SUM(S.Quantite), 0) AS Stock
FROM ARTICLE A
LEFT JOIN STOCKER S ON S.RefArt = A.RefArt
GROUP BY A.RefArt, A.Designation, A.StockMini
HAVING COALESCE(SUM(S.Quantite), 0) < A.StockMini;

-- R5. Valeur du stock (attendu : EMB 3 528 ; PIE 1 680)
SELECT A.CodeFam, SUM(S.Quantite * P.PrixMin) AS Valeur
FROM STOCKER S
JOIN ARTICLE A ON A.RefArt = S.RefArt
JOIN (SELECT RefArt, MIN(PrixAch) AS PrixMin
      FROM FOURNIR GROUP BY RefArt) P ON P.RefArt = S.RefArt
GROUP BY A.CodeFam;

-- R5 sans la sous-requête, pour voir le double comptage (attendu : EMB 5 376)
SELECT A.CodeFam, SUM(S.Quantite * F.PrixAch) AS Valeur
FROM STOCKER S
JOIN ARTICLE A ON A.RefArt = S.RefArt
JOIN FOURNIR F ON F.RefArt = S.RefArt
GROUP BY A.CodeFam;

-- R6. Stock insuffisant pour les commandes en attente (attendu : A001, 550 pour 480)
SELECT D.RefArt, D.Demande, COALESCE(K.Stock, 0) AS Stock
FROM (SELECT L.RefArt, SUM(L.QteCdee) AS Demande
      FROM CONTENIR L
      JOIN COMMANDE C ON C.NumCde = L.NumCde
      WHERE C.NumExp IS NULL
      GROUP BY L.RefArt) D
LEFT JOIN (SELECT RefArt, SUM(Quantite) AS Stock
           FROM STOCKER GROUP BY RefArt) K ON K.RefArt = D.RefArt
WHERE D.Demande > COALESCE(K.Stock, 0);

-- R7. Réceptions anormales (attendu : aucune ligne)
SELECT R.NumRec, R.CodeFour, L.RefArt
FROM RECEPTION R
JOIN COMPORTER L ON L.NumRec = R.NumRec
LEFT JOIN FOURNIR F ON F.CodeFour = R.CodeFour AND F.RefArt = L.RefArt
WHERE F.RefArt IS NULL;

-- Réception anormale ajoutée pour tester R7 : F01 livre un article qu'il ne fournit pas
INSERT INTO RECEPTION VALUES ('R2026-04', '2026-10-16', 'F01');
INSERT INTO COMPORTER VALUES ('R2026-04', 'A003', 10);

-- R7 après l'ajout (attendu : R2026-04, F01, A003)
SELECT R.NumRec, R.CodeFour, L.RefArt
FROM RECEPTION R
JOIN COMPORTER L ON L.NumRec = R.NumRec
LEFT JOIN FOURNIR F ON F.CodeFour = R.CodeFour AND F.RefArt = L.RefArt
WHERE F.RefArt IS NULL;
