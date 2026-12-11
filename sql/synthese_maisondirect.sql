-- =====================================================================
-- Projet de synthèse : l'application MaisonDirect.
-- Les 17 tables du MLD (étape 3), les cinq fiches du livre, un petit jeu
-- d'essai complémentaire, puis les requêtes R1 à R10 (étape 6).
-- Le livre montre quatre CREATE TABLE ; les treize autres suivent le même
-- modèle. Le jeu d'essai (commandes CDE-2026-10459 à 10461) est construit
-- pour reproduire les chiffres cités par le livre : deux commandes sur
-- quatre en retard (R2), 12 lignes par heure et 18 sans filtre (R3).
-- Données fictives, montants en UM.
-- =====================================================================

CREATE TABLE FAMILLE (
  CodeFam  VARCHAR(4)  PRIMARY KEY,
  LibFam   VARCHAR(30) NOT NULL
);

CREATE TABLE ARTICLE (
  RefArt       VARCHAR(7)    PRIMARY KEY,
  Designation  VARCHAR(40)   NOT NULL,
  PrixTTC      DECIMAL(10,2) NOT NULL CHECK (PrixTTC >= 0),
  TauxTVA      DECIMAL(4,2)  NOT NULL CHECK (TauxTVA >= 0),
  PoidsU       DECIMAL(6,3)  CHECK (PoidsU > 0),
  CodeFam      VARCHAR(4)    NOT NULL REFERENCES FAMILLE (CodeFam)
);

CREATE TABLE EMPLACEMENT (
  CodeEmpl VARCHAR(10) PRIMARY KEY,
  Zone     CHAR(1)     NOT NULL,
  TypeEmpl VARCHAR(7)  NOT NULL CHECK (TypeEmpl IN ('picking', 'réserve')),
  QteEmpl  INTEGER     NOT NULL CHECK (QteEmpl >= 0),
  RefArt   VARCHAR(7)  REFERENCES ARTICLE (RefArt),
  CHECK (RefArt IS NOT NULL OR QteEmpl = 0)
);

CREATE TABLE CLIENT (
  CodeClient  VARCHAR(8)  PRIMARY KEY,
  Nom         VARCHAR(30) NOT NULL,
  Prenom      VARCHAR(30),
  Adresse     VARCHAR(80),
  Ville       VARCHAR(30),
  Email       VARCHAR(60),
  Tel         VARCHAR(20)
);

CREATE TABLE COMMANDE (
  NumCde       VARCHAR(15)  PRIMARY KEY,
  DateCde      DATE         NOT NULL,
  Canal        VARCHAR(12)  NOT NULL CHECK (Canal IN ('site', 'application', 'téléphone')),
  DateLivSouh  DATE,
  FraisPort    DECIMAL(8,2) NOT NULL DEFAULT 0 CHECK (FraisPort >= 0),
  Statut       VARCHAR(12),
  CodeClient   VARCHAR(8)   NOT NULL REFERENCES CLIENT (CodeClient)
);

CREATE TABLE CONTENIR (
  NumCde        VARCHAR(15)   REFERENCES COMMANDE (NumCde),
  RefArt        VARCHAR(7)    REFERENCES ARTICLE (RefArt),
  QteCdee       INTEGER       NOT NULL CHECK (QteCdee > 0),
  PrixApplique  DECIMAL(10,2) NOT NULL CHECK (PrixApplique >= 0),
  PRIMARY KEY (NumCde, RefArt)
);

CREATE TABLE EMPLOYE (
  Matricule  VARCHAR(4)  PRIMARY KEY,
  NomEmp     VARCHAR(40) NOT NULL,
  Fonction   VARCHAR(20)
);

CREATE TABLE VAGUE (
  NumVague   VARCHAR(12) PRIMARY KEY,
  DateVague  DATE        NOT NULL,
  HeureLanc  TIME        NOT NULL
);

CREATE TABLE BON_PREP (
  NumBP        VARCHAR(15) PRIMARY KEY,
  DateBP       DATE        NOT NULL,
  HeureDebPrep TIME,
  HeureFinPrep TIME,
  NumCde       VARCHAR(15) NOT NULL UNIQUE REFERENCES COMMANDE (NumCde),
  NumVague     VARCHAR(12) NOT NULL REFERENCES VAGUE (NumVague),
  Matricule    VARCHAR(4)  NOT NULL REFERENCES EMPLOYE (Matricule),
  CHECK (HeureFinPrep > HeureDebPrep)
);

CREATE TABLE PRELEVER (
  NumBP         VARCHAR(15) REFERENCES BON_PREP (NumBP),
  CodeEmpl      VARCHAR(10) REFERENCES EMPLACEMENT (CodeEmpl),
  Ordre         INTEGER     NOT NULL CHECK (Ordre > 0),
  QteAPrelever  INTEGER     NOT NULL CHECK (QteAPrelever > 0),
  QtePrelevee   INTEGER     CHECK (QtePrelevee >= 0),
  PRIMARY KEY (NumBP, CodeEmpl),
  UNIQUE (NumBP, Ordre)
);

CREATE TABLE TRANSPORTEUR (
  CodeTransp  VARCHAR(5)  PRIMARY KEY,
  NomTransp   VARCHAR(30) NOT NULL,
  DelaiStd    INTEGER     CHECK (DelaiStd > 0)
);

CREATE TABLE BON_LIVRAISON (
  NumBL          VARCHAR(15) PRIMARY KEY,
  DateExp        DATE        NOT NULL,
  NumSuivi       VARCHAR(20),
  DatePrevLiv    DATE,
  DateReelleLiv  DATE,
  NumCde         VARCHAR(15) NOT NULL UNIQUE REFERENCES COMMANDE (NumCde),
  CodeTransp     VARCHAR(5)  NOT NULL REFERENCES TRANSPORTEUR (CodeTransp)
);

CREATE TABLE COLIS (
  NumBL    VARCHAR(15) REFERENCES BON_LIVRAISON (NumBL),
  NumColis INTEGER,
  Poids    DECIMAL(5,2) CHECK (Poids > 0),
  PRIMARY KEY (NumBL, NumColis)
);

CREATE TABLE EMBALLER (
  NumBL    VARCHAR(15),
  NumColis INTEGER,
  RefArt   VARCHAR(7) REFERENCES ARTICLE (RefArt),
  QteColis INTEGER NOT NULL CHECK (QteColis > 0),
  PRIMARY KEY (NumBL, NumColis, RefArt),
  FOREIGN KEY (NumBL, NumColis) REFERENCES COLIS (NumBL, NumColis)
);

CREATE TABLE FACTURE (
  NumFact   VARCHAR(15) PRIMARY KEY,
  DateFact  DATE        NOT NULL,
  NumCde    VARCHAR(15) NOT NULL UNIQUE REFERENCES COMMANDE (NumCde)
);

CREATE TABLE INVENTAIRE (
  NumInv     VARCHAR(15) PRIMARY KEY,
  DateInv    DATE        NOT NULL,
  ZoneInv    CHAR(1)     NOT NULL,
  Matricule  VARCHAR(4)  NOT NULL REFERENCES EMPLOYE (Matricule)
);

CREATE TABLE COMPTER (
  NumInv      VARCHAR(15) REFERENCES INVENTAIRE (NumInv),
  CodeEmpl    VARCHAR(10) REFERENCES EMPLACEMENT (CodeEmpl),
  QteTheo     INTEGER     NOT NULL CHECK (QteTheo >= 0),
  QteComptee  INTEGER     NOT NULL CHECK (QteComptee >= 0),
  PRIMARY KEY (NumInv, CodeEmpl)
);

-- Référentiels
INSERT INTO FAMILLE VALUES ('PEM', 'Petit électroménager'), ('CUI', 'Cuisson');

INSERT INTO ARTICLE VALUES
  ('AR-1201', 'Bouilloire inox 1,7 L',          249.00, 20, 1.20, 'PEM'),
  ('AR-1202', 'Bouilloire verre 1,5 L',         229.00, 20, 1.40, 'PEM'),
  ('AR-2210', 'Grille-pain 2 fentes',           199.00, 20, 1.60, 'PEM'),
  ('AR-3307', 'Robot pâtissier 1000 W',        1290.00, 20, 7.50, 'PEM'),
  ('AR-0815', 'Lot de 3 poêles antiadhésives',  459.00, 20, 1.70, 'CUI');

INSERT INTO EMPLACEMENT VALUES
  ('A-03-02-1', 'A', 'picking', 44, 'AR-1201'),
  ('A-03-02-2', 'A', 'picking', 30, 'AR-1202'),
  ('A-04-01-1', 'A', 'picking', 13, 'AR-2210'),
  ('B-07-04-1', 'B', 'picking', 18, 'AR-0815'),
  ('C-11-01-2', 'C', 'picking',  6, 'AR-3307'),
  ('C-12-01-1', 'C', 'réserve',  0, NULL);

INSERT INTO CLIENT VALUES
  ('CL-5521', 'Bennani', 'Salma', 'Quartier des Jardins', NULL, NULL, NULL),
  ('CL-5530', 'Client',  'Deux',  NULL, NULL, NULL, NULL);

INSERT INTO EMPLOYE VALUES
  ('P07', 'Hamza Alami',  'préparateur'),
  ('P11', 'Karim Lahlou', 'compteur');

INSERT INTO VAGUE VALUES ('V3', '2026-10-23', '09:00');

INSERT INTO TRANSPORTEUR VALUES ('TR-02', 'RapidColis', 2);

-- Les cinq fiches du livre
INSERT INTO COMMANDE VALUES
  ('CDE-2026-10458', '2026-10-22', 'site', '2026-10-25', 0, 'facturée', 'CL-5521');
INSERT INTO CONTENIR VALUES
  ('CDE-2026-10458', 'AR-1201', 2,  249.00),
  ('CDE-2026-10458', 'AR-3307', 1, 1290.00),
  ('CDE-2026-10458', 'AR-0815', 1,  459.00);

INSERT INTO BON_PREP VALUES
  ('BP-2026-20877', '2026-10-23', '09:04', '09:21', 'CDE-2026-10458', 'V3', 'P07');
INSERT INTO PRELEVER VALUES
  ('BP-2026-20877', 'A-03-02-1', 1, 2, 2),
  ('BP-2026-20877', 'B-07-04-1', 2, 1, 1),
  ('BP-2026-20877', 'C-11-01-2', 3, 1, 1);

INSERT INTO BON_LIVRAISON VALUES
  ('BL-2026-18342', '2026-10-23', 'RC7788123401', '2026-10-25', '2026-10-25', 'CDE-2026-10458', 'TR-02');
INSERT INTO COLIS VALUES ('BL-2026-18342', 1, 4.2), ('BL-2026-18342', 2, 7.8);
INSERT INTO EMBALLER VALUES
  ('BL-2026-18342', 1, 'AR-1201', 2),
  ('BL-2026-18342', 1, 'AR-0815', 1),
  ('BL-2026-18342', 2, 'AR-3307', 1);

INSERT INTO FACTURE VALUES ('FA-2026-09931', '2026-10-23', 'CDE-2026-10458');

INSERT INTO INVENTAIRE VALUES ('INV-2026-044', '2026-10-31', 'A', 'P11');
INSERT INTO COMPTER VALUES
  ('INV-2026-044', 'A-03-02-1', 46, 44),
  ('INV-2026-044', 'A-03-02-2', 30, 30),
  ('INV-2026-044', 'A-04-01-1', 12, 13);

-- Jeu d'essai complémentaire (absent du livre)
-- CDE-2026-10459 : expédiée le lendemain, colis jamais livré (date réelle vide)
-- CDE-2026-10460 : en préparation (bon sans heure de fin), jamais expédiée
-- CDE-2026-10461 : ni préparée ni expédiée
INSERT INTO COMMANDE VALUES
  ('CDE-2026-10459', '2026-10-22', 'application', '2026-10-26', 0, 'expédiée',  'CL-5530'),
  ('CDE-2026-10460', '2026-10-22', 'site',        '2026-10-26', 0, 'en cours',  'CL-5530'),
  ('CDE-2026-10461', '2026-10-23', 'téléphone',   '2026-10-27', 0, 'enregistrée', 'CL-5521');
INSERT INTO CONTENIR VALUES
  ('CDE-2026-10459', 'AR-1202', 1, 229.00),
  ('CDE-2026-10459', 'AR-2210', 1, 199.00),
  ('CDE-2026-10459', 'AR-0815', 1, 459.00),
  ('CDE-2026-10460', 'AR-1201', 1, 249.00),
  ('CDE-2026-10460', 'AR-2210', 1, 199.00),
  ('CDE-2026-10460', 'AR-3307', 1, 1290.00),
  ('CDE-2026-10461', 'AR-1202', 2, 229.00);

INSERT INTO BON_PREP VALUES
  ('BP-2026-20878', '2026-10-23', '09:21', '09:34', 'CDE-2026-10459', 'V3', 'P07'),
  ('BP-2026-20879', '2026-10-23', '09:35', NULL,    'CDE-2026-10460', 'V3', 'P07');
INSERT INTO PRELEVER VALUES
  ('BP-2026-20878', 'A-03-02-2', 1, 1, 1),
  ('BP-2026-20878', 'A-04-01-1', 2, 1, 1),
  ('BP-2026-20878', 'B-07-04-1', 3, 1, 1),
  ('BP-2026-20879', 'A-03-02-1', 1, 1, 1),
  ('BP-2026-20879', 'A-04-01-1', 2, 1, 1),
  ('BP-2026-20879', 'C-11-01-2', 3, 1, 0);       -- robot pas encore prélevé

INSERT INTO BON_LIVRAISON VALUES
  ('BL-2026-18350', '2026-10-23', 'RC7788123455', '2026-10-25', NULL, 'CDE-2026-10459', 'TR-02');
INSERT INTO COLIS VALUES ('BL-2026-18350', 1, 4.9);
INSERT INTO EMBALLER VALUES
  ('BL-2026-18350', 1, 'AR-1202', 1),
  ('BL-2026-18350', 1, 'AR-2210', 1),
  ('BL-2026-18350', 1, 'AR-0815', 1);

-- R1. Facture (attendu pour FA-2026-09931 : 1 872,50 HT ; 374,50 TVA ; 2 247,00 TTC)
SELECT NumFact, SUM(HT) AS TotalHT, SUM(TTC) - SUM(HT) AS TVA, SUM(TTC) AS TotalTTC
FROM (SELECT F.NumFact,
             C.QteCdee * C.PrixApplique AS TTC,
             ROUND(C.QteCdee * C.PrixApplique / (1 + A.TauxTVA / 100.0), 2) AS HT
      FROM FACTURE F
      JOIN CONTENIR C ON C.NumCde = F.NumCde
      JOIN ARTICLE A  ON A.RefArt = C.RefArt) L
GROUP BY NumFact;

-- R2. Taux de service (attendu : 50 %, deux commandes sur quatre en retard)
SELECT 100.0 * SUM(CASE WHEN B.DateExp <= Cd.DateCde + INTERVAL '1' DAY THEN 1 ELSE 0 END)
       / COUNT(*) AS TauxService
FROM COMMANDE Cd
LEFT JOIN BON_LIVRAISON B ON B.NumCde = Cd.NumCde
WHERE Cd.DateCde + INTERVAL '1' DAY < CURRENT_DATE;

-- R2 avec une jointure simple, pour voir l'erreur (attendu : 100 %, faux)
SELECT 100.0 * SUM(CASE WHEN B.DateExp <= Cd.DateCde + INTERVAL '1' DAY THEN 1 ELSE 0 END)
       / COUNT(*) AS TauxService
FROM COMMANDE Cd
JOIN BON_LIVRAISON B ON B.NumCde = Cd.NumCde
WHERE Cd.DateCde + INTERVAL '1' DAY < CURRENT_DATE;

-- R3. Productivité en lignes par heure (attendu : 12)
SELECT B.Matricule,
       SUM(L.NbLignes) / SUM(EXTRACT(EPOCH FROM B.HeureFinPrep - B.HeureDebPrep) / 3600)
         AS LignesParHeure
FROM BON_PREP B
JOIN (SELECT NumBP, COUNT(*) AS NbLignes FROM PRELEVER GROUP BY NumBP) L
  ON L.NumBP = B.NumBP
WHERE B.HeureFinPrep IS NOT NULL
GROUP BY B.Matricule;

-- R3 sans la condition sur les bons en cours (attendu : 18, faux)
SELECT B.Matricule,
       SUM(L.NbLignes) / SUM(EXTRACT(EPOCH FROM B.HeureFinPrep - B.HeureDebPrep) / 3600)
         AS LignesParHeure
FROM BON_PREP B
JOIN (SELECT NumBP, COUNT(*) AS NbLignes FROM PRELEVER GROUP BY NumBP) L
  ON L.NumBP = B.NumBP
GROUP BY B.Matricule;

-- R4. Chiffre d'affaires TTC par famille et par mois
SELECT F.LibFam, EXTRACT(YEAR FROM Cd.DateCde) AS An, EXTRACT(MONTH FROM Cd.DateCde) AS Mois,
       SUM(C.QteCdee * C.PrixApplique) AS CA_TTC
FROM FAMILLE F
JOIN ARTICLE A   ON A.CodeFam = F.CodeFam
JOIN CONTENIR C  ON C.RefArt = A.RefArt
JOIN COMMANDE Cd ON Cd.NumCde = C.NumCde
GROUP BY F.LibFam, EXTRACT(YEAR FROM Cd.DateCde), EXTRACT(MONTH FROM Cd.DateCde)
ORDER BY F.LibFam;

-- R5. Écarts d'inventaire par zone (attendu zone A : -299 net, 697 en valeur absolue)
SELECT E.Zone,
       SUM((K.QteComptee - K.QteTheo) * A.PrixTTC)      AS EcartNet,
       SUM(ABS(K.QteComptee - K.QteTheo) * A.PrixTTC)   AS EcartAbsolu
FROM COMPTER K
JOIN EMPLACEMENT E ON E.CodeEmpl = K.CodeEmpl
JOIN ARTICLE A     ON A.RefArt = E.RefArt
GROUP BY E.Zone;

-- R6. Livraisons en retard par transporteur (attendu : RapidColis, 1 : le colis jamais livré)
SELECT T.NomTransp, COUNT(*) AS NbRetards
FROM BON_LIVRAISON B
JOIN TRANSPORTEUR T ON T.CodeTransp = B.CodeTransp
WHERE COALESCE(B.DateReelleLiv, CURRENT_DATE) > B.DatePrevLiv
GROUP BY T.NomTransp;

-- R7. Prélèvements insuffisants (attendu : BP-2026-20879, le robot)
SELECT NumBP, CodeEmpl, QteAPrelever, QtePrelevee
FROM PRELEVER
WHERE QtePrelevee < QteAPrelever;

-- R8. Articles sous un seuil. Le livre écrit « :seuil » (paramètre saisi à
-- l'exécution) ; ici, le seuil vaut 15 (attendu : AR-2210 à 13 et AR-3307 à 6)
SELECT A.RefArt, A.Designation, COALESCE(SUM(E.QteEmpl), 0) AS Stock
FROM ARTICLE A
LEFT JOIN EMPLACEMENT E ON E.RefArt = A.RefArt
GROUP BY A.RefArt, A.Designation
HAVING COALESCE(SUM(E.QteEmpl), 0) < 15;

-- R10. Contrôle des colis (attendu : aucune ligne)
SELECT C.NumCde, C.RefArt, C.QteCdee, COALESCE(SUM(E.QteColis), 0) AS QteEmballee
FROM CONTENIR C
JOIN BON_LIVRAISON B ON B.NumCde = C.NumCde
LEFT JOIN EMBALLER E ON E.NumBL = B.NumBL AND E.RefArt = C.RefArt
GROUP BY C.NumCde, C.RefArt, C.QteCdee
HAVING COALESCE(SUM(E.QteColis), 0) <> C.QteCdee;

-- La faille de l'étape 10 : si le taux de TVA passe à 10 %, la facture
-- déjà émise change (attendu : 2 042,73 HT et 204,27 de TVA)
UPDATE ARTICLE SET TauxTVA = 10;

-- R1 après le changement de taux
SELECT NumFact, SUM(HT) AS TotalHT, SUM(TTC) - SUM(HT) AS TVA, SUM(TTC) AS TotalTTC
FROM (SELECT F.NumFact,
             C.QteCdee * C.PrixApplique AS TTC,
             ROUND(C.QteCdee * C.PrixApplique / (1 + A.TauxTVA / 100.0), 2) AS HT
      FROM FACTURE F
      JOIN CONTENIR C ON C.NumCde = F.NumCde
      JOIN ARTICLE A  ON A.RefArt = C.RefArt) L
GROUP BY NumFact;
