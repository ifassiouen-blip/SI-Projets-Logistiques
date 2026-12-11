-- =====================================================================
-- Cas 4 : achats et catalogues fournisseurs.
-- MLD de l'étape 4 et requêtes du corrigé. Le bon CA-2026-0512 et les
-- catalogues viennent du livre. La ligne hors catalogue est ajoutée pour
-- tester le contrôle de RG7. Données fictives, montants en UM.
-- =====================================================================

CREATE TABLE FOURNISSEUR (
  CodeFour      VARCHAR(4)  PRIMARY KEY,
  RaisonSoc     VARCHAR(40) NOT NULL,
  Ville         VARCHAR(30),
  DelaiContrat  INTEGER     CHECK (DelaiContrat > 0)
);

CREATE TABLE ARTICLE (
  RefArt       VARCHAR(6)  PRIMARY KEY,
  Designation  VARCHAR(40) NOT NULL,
  Unite        VARCHAR(10)
);

CREATE TABLE ACHETEUR (
  CodeAch  VARCHAR(4)  PRIMARY KEY,
  NomAch   VARCHAR(30)
);

CREATE TABLE CATALOGUER (
  CodeFour       VARCHAR(4)    REFERENCES FOURNISSEUR(CodeFour),
  RefArt         VARCHAR(6)    REFERENCES ARTICLE(RefArt),
  PrixCatalogue  DECIMAL(10,2) NOT NULL CHECK (PrixCatalogue >= 0),
  PRIMARY KEY (CodeFour, RefArt)
);

CREATE TABLE CDE_ACHAT (
  NumCA        VARCHAR(12) PRIMARY KEY,
  DateCA       DATE        NOT NULL,
  DateLivSouh  DATE,
  Statut       VARCHAR(8)  CHECK (Statut IN ('émise', 'livrée', 'soldée')),
  CodeFour     VARCHAR(4)  NOT NULL REFERENCES FOURNISSEUR(CodeFour),
  CodeAch      VARCHAR(4)  NOT NULL REFERENCES ACHETEUR(CodeAch)
);

CREATE TABLE PORTER (
  NumCA        VARCHAR(12)   REFERENCES CDE_ACHAT(NumCA),
  RefArt       VARCHAR(6)    REFERENCES ARTICLE(RefArt),
  QteCdee      INTEGER       NOT NULL CHECK (QteCdee > 0),
  PrixNegocie  DECIMAL(10,2) NOT NULL CHECK (PrixNegocie >= 0),
  PRIMARY KEY (NumCA, RefArt)
);

INSERT INTO FOURNISSEUR VALUES
  ('F044', 'Sud Cartonnage',        'Valmont', 7),
  ('F051', 'Emballages du Parc',    'Ville B', 10);

INSERT INTO ARTICLE VALUES
  ('CT-10', 'Caisse carton 10 kg',   'pièce'),
  ('CT-15', 'Caisse carton 15 kg',   'pièce'),
  ('PL-01', 'Palette bois 80 x 120', 'pièce'),
  ('FI-02', 'Film étirable',         'rouleau');

INSERT INTO ACHETEUR VALUES ('A03', 'Mme Berrada');

INSERT INTO CATALOGUER VALUES
  ('F044', 'CT-10', 4.30), ('F051', 'CT-10', 4.10),
  ('F044', 'CT-15', 5.00),
  ('F044', 'PL-01', 65.00), ('F051', 'PL-01', 68.00),
  ('F051', 'FI-02', 12.00);

INSERT INTO CDE_ACHAT VALUES
  ('CA-2026-0512', '2026-10-05', '2026-10-12', 'émise', 'F044', 'A03');

INSERT INTO PORTER VALUES
  ('CA-2026-0512', 'CT-10', 5000,  4.20),
  ('CA-2026-0512', 'CT-15', 3000,  5.10),
  ('CA-2026-0512', 'PL-01',  200, 65.00);

-- Montant HT de chaque commande (attendu : 49 300,00)
SELECT C.NumCA,
       COALESCE(SUM(P.QteCdee * P.PrixNegocie), 0) AS MontantHT
FROM CDE_ACHAT C
LEFT JOIN PORTER P ON P.NumCA = C.NumCA
GROUP BY C.NumCA;

-- Fournisseur le moins cher au catalogue pour chaque article
SELECT CT.RefArt, CT.CodeFour, CT.PrixCatalogue
FROM CATALOGUER CT
WHERE CT.PrixCatalogue = (SELECT MIN(X.PrixCatalogue)
                          FROM CATALOGUER X
                          WHERE X.RefArt = CT.RefArt)
ORDER BY CT.RefArt;

-- Lignes payées plus cher que le catalogue du fournisseur (attendu : CT-15, surcoût 300,00)
SELECT P.NumCA, P.RefArt, P.PrixNegocie, CT.PrixCatalogue,
       P.QteCdee * (P.PrixNegocie - CT.PrixCatalogue) AS Surcout
FROM PORTER P
JOIN CDE_ACHAT C ON C.NumCA = P.NumCA
JOIN CATALOGUER CT ON CT.CodeFour = C.CodeFour
                  AND CT.RefArt = P.RefArt
WHERE P.PrixNegocie > CT.PrixCatalogue;

-- Ligne hors catalogue, ajoutée pour tester le contrôle de RG7
INSERT INTO PORTER VALUES ('CA-2026-0512', 'FI-02', 50, 12.00);

-- Requête de contrôle RG7 (attendu : FI-02 chez F044)
SELECT P.NumCA, C.CodeFour, P.RefArt
FROM PORTER P
JOIN CDE_ACHAT C ON C.NumCA = P.NumCA
WHERE NOT EXISTS (SELECT 1 FROM CATALOGUER CT
                  WHERE CT.CodeFour = C.CodeFour
                    AND CT.RefArt = P.RefArt);

-- Variante du corrigé : RG7 garantie par la structure (clés étrangères composées).
-- Avec ces tables, la ligne FI-02 chez F044 serait refusée à l'insertion.
CREATE TABLE CDE_ACHAT_V (
  NumCA     VARCHAR(12) PRIMARY KEY,
  DateCA    DATE        NOT NULL,
  CodeFour  VARCHAR(4)  NOT NULL REFERENCES FOURNISSEUR(CodeFour),
  UNIQUE (NumCA, CodeFour)
);

CREATE TABLE PORTER_V (
  NumCA     VARCHAR(12),
  CodeFour  VARCHAR(4),
  RefArt    VARCHAR(6),
  QteCdee   INTEGER NOT NULL,
  PRIMARY KEY (NumCA, RefArt),
  FOREIGN KEY (NumCA, CodeFour) REFERENCES CDE_ACHAT_V (NumCA, CodeFour),
  FOREIGN KEY (CodeFour, RefArt) REFERENCES CATALOGUER (CodeFour, RefArt)
);
