-- =====================================================================
-- Cas 1 : GMAO (usine MecaPlast). MLD de l'étape 4 et requêtes du corrigé.
-- Le bon BI-2026-1184 et les prix 12,50 et 186,00 viennent du livre.
-- Les autres lignes sont ajoutées pour exercer les requêtes (machine sans
-- panne, intervention sans technicien, atelier vide). Données fictives.
-- =====================================================================

CREATE TABLE ATELIER (
  CodeAtelier  VARCHAR(4)  PRIMARY KEY,
  LibAtelier   VARCHAR(30),
  Responsable  VARCHAR(30)
);

CREATE TABLE MACHINE (
  CodeMachine  VARCHAR(5)  PRIMARY KEY,
  Designation  VARCHAR(40),
  DateMES      DATE,
  CodeAtelier  VARCHAR(4)  NOT NULL REFERENCES ATELIER(CodeAtelier)
);

CREATE TABLE TECHNICIEN (
  Matricule      VARCHAR(5)  PRIMARY KEY,
  NomTech        VARCHAR(30),
  Qualification  VARCHAR(20)
);

CREATE TABLE PIECE (
  CodePiece  VARCHAR(5)   PRIMARY KEY,
  LibPiece   VARCHAR(40),
  PrixUnit   DECIMAL(8,2) CHECK (PrixUnit >= 0),
  QteStock   INTEGER      CHECK (QteStock >= 0)
);

CREATE TABLE INTERVENTION (
  NumInterv    VARCHAR(12) PRIMARY KEY,
  TypeInterv   VARCHAR(10) NOT NULL CHECK (TypeInterv IN ('préventive', 'corrective')),
  Debut        TIMESTAMP   NOT NULL,
  Fin          TIMESTAMP,
  Description  VARCHAR(200),
  CodeMachine  VARCHAR(5)  NOT NULL REFERENCES MACHINE(CodeMachine),
  CHECK (Fin > Debut)
);

CREATE TABLE REALISER (
  NumInterv  VARCHAR(12)  REFERENCES INTERVENTION(NumInterv),
  Matricule  VARCHAR(5)   REFERENCES TECHNICIEN(Matricule),
  NbHeures   DECIMAL(4,2) NOT NULL CHECK (NbHeures > 0),
  PRIMARY KEY (NumInterv, Matricule)
);

CREATE TABLE CONSOMMER (
  NumInterv     VARCHAR(12)  REFERENCES INTERVENTION(NumInterv),
  CodePiece     VARCHAR(5)   REFERENCES PIECE(CodePiece),
  QteConso      INTEGER      NOT NULL CHECK (QteConso > 0),
  PrixApplique  DECIMAL(8,2) NOT NULL CHECK (PrixApplique >= 0),
  PRIMARY KEY (NumInterv, CodePiece)
);

INSERT INTO ATELIER VALUES
  ('A2', 'Injection', 'M. Tazi'),
  ('A3', 'Extrusion', 'Mme Idrissi'),
  ('A5', 'Nouvel atelier', 'M. Berrada');           -- sans machine : contrôle RG2

INSERT INTO MACHINE VALUES
  ('M07', 'Presse à injecter 250 t', '2019-03-01', 'A2'),
  ('M08', 'Presse à injecter 400 t', '2021-06-15', 'A2'),
  ('M12', 'Extrudeuse 60 mm',        '2018-01-10', 'A3');

INSERT INTO TECHNICIEN VALUES
  ('T105', 'Benali', 'hydraulicien'),
  ('T112', 'Haddad', 'électricien');

INSERT INTO PIECE VALUES
  ('P330', 'Joint torique 40 mm',    13.20, 150),     -- prix actuel, après hausse
  ('P512', 'Flexible HP 1/2 pouce', 186.00,  12);

INSERT INTO INTERVENTION VALUES
  ('BI-2026-1184', 'corrective', '2026-10-14 08:30', '2026-10-14 11:45', 'Fuite hydraulique', 'M07'),
  ('BI-2026-1190', 'préventive', '2026-10-20 14:00', '2026-10-20 16:00', 'Graissage',         'M07'),
  ('BI-2026-1201', 'corrective', '2026-10-31 22:00', '2026-11-01 01:30', 'Arrêt vis',         'M12'),
  ('BI-2026-1205', 'corrective', '2026-11-03 09:00', NULL,               'En cours',          'M12');

INSERT INTO REALISER VALUES
  ('BI-2026-1184', 'T105', 3.25),
  ('BI-2026-1184', 'T112', 1.50),
  ('BI-2026-1190', 'T105', 2.00),
  ('BI-2026-1201', 'T112', 3.50);
  -- BI-2026-1205 n'a encore aucun technicien : contrôle RG4

INSERT INTO CONSOMMER VALUES
  ('BI-2026-1184', 'P330', 4,  12.50),                -- prix du jour (RG7)
  ('BI-2026-1184', 'P512', 1, 186.00);

-- Coût des pièces par intervention (attendu : BI-2026-1184 = 236,00 ; les autres 0)
SELECT I.NumInterv,
       COALESCE(SUM(C.QteConso * C.PrixApplique), 0) AS CoutPieces
FROM INTERVENTION I
LEFT JOIN CONSOMMER C ON C.NumInterv = I.NumInterv
GROUP BY I.NumInterv
ORDER BY I.NumInterv;

-- Heures par technicien, interventions commencées en octobre 2026 (31 octobre 22 h compris)
SELECT T.Matricule, T.NomTech, SUM(R.NbHeures) AS TotalHeures
FROM TECHNICIEN T
JOIN REALISER R ON R.Matricule = T.Matricule
JOIN INTERVENTION I ON I.NumInterv = R.NumInterv
WHERE I.Debut >= '2026-10-01' AND I.Debut < '2026-11-01'
GROUP BY T.Matricule, T.NomTech
ORDER BY T.Matricule;

-- Interventions correctives par machine (0 compris : M08)
SELECT M.CodeMachine, COUNT(I.NumInterv) AS NbCorrectives
FROM MACHINE M
LEFT JOIN INTERVENTION I
       ON I.CodeMachine = M.CodeMachine
      AND I.TypeInterv = 'corrective'
GROUP BY M.CodeMachine
ORDER BY M.CodeMachine;

-- Requête de contrôle : intervention sans technicien, atelier sans machine
SELECT 'INTERVENTION' AS Objet, I.NumInterv AS Code
FROM INTERVENTION I
WHERE NOT EXISTS (SELECT 1 FROM REALISER R
                  WHERE R.NumInterv = I.NumInterv)
UNION ALL
SELECT 'ATELIER', A.CodeAtelier
FROM ATELIER A
WHERE NOT EXISTS (SELECT 1 FROM MACHINE M
                  WHERE M.CodeAtelier = A.CodeAtelier);
