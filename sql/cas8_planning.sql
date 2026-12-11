-- =====================================================================
-- Cas 8 : planning des équipes d'entrepôt (DistriPlus).
-- MLD de l'étape 4 et requêtes du corrigé. Le planning de la semaine 44
-- vient du livre ; dates d'embauche, dates d'obtention et durée de validité
-- (5 ans) sont ajoutées. E130 et E140 servent à tester la requête de
-- contrôle. Données fictives. L'intervalle est écrit en syntaxe PostgreSQL.
-- =====================================================================

CREATE TABLE EQUIPE (
  CodeEquipe   VARCHAR(2)  PRIMARY KEY,
  HeureDebut   TIME        NOT NULL,
  HeureFin     TIME        NOT NULL,
  Responsable  VARCHAR(30)
);

CREATE TABLE EMPLOYE (
  Matricule     VARCHAR(5)  PRIMARY KEY,
  NomEmp        VARCHAR(30) NOT NULL,
  DateEmbauche  DATE        NOT NULL,
  CodeEquipe    VARCHAR(2)  NOT NULL REFERENCES EQUIPE(CodeEquipe)
);

CREATE TABLE HABILITATION (
  CodeHab     VARCHAR(8)  PRIMARY KEY,
  LibHab      VARCHAR(40),
  DureeValid  INTEGER     NOT NULL CHECK (DureeValid > 0)
);

CREATE TABLE DETENIR (
  Matricule      VARCHAR(5) REFERENCES EMPLOYE(Matricule),
  CodeHab        VARCHAR(8) REFERENCES HABILITATION(CodeHab),
  DateObtention  DATE       NOT NULL,
  PRIMARY KEY (Matricule, CodeHab)
);

CREATE TABLE POSTE (
  CodePoste  VARCHAR(4)  PRIMARY KEY,
  LibPoste   VARCHAR(30),
  Zone       VARCHAR(10),
  CodeHab    VARCHAR(8)  REFERENCES HABILITATION(CodeHab)
);

CREATE TABLE AFFECTER (
  Matricule  VARCHAR(5)   REFERENCES EMPLOYE(Matricule),
  DateJour   DATE,
  CodePoste  VARCHAR(4)   NOT NULL REFERENCES POSTE(CodePoste),
  NbHeures   DECIMAL(4,2) NOT NULL CHECK (NbHeures > 0 AND NbHeures <= 10),
  PRIMARY KEY (Matricule, DateJour)
);

INSERT INTO EQUIPE VALUES
  ('A', '06:00', '14:00', 'Mme Tazi'),
  ('B', '14:00', '22:00', 'M. Alami');

INSERT INTO EMPLOYE VALUES
  ('E101', 'Saidi', '2019-04-01', 'A'),
  ('E102', 'Rami',  '2021-09-15', 'A'),
  ('E115', 'Fassi', '2018-02-01', 'B'),
  ('E120', 'Naji',  '2017-06-12', 'B'),
  ('E125', 'Nouvel employé', '2026-11-02', 'B');   -- sans affectation en semaine 44

INSERT INTO HABILITATION VALUES ('CACES3', 'CACES catégorie 3', 5);

-- Le CACES de E120 expire le 31/10/2026 : il est encore valable le vendredi 30
INSERT INTO DETENIR VALUES ('E120', 'CACES3', '2021-10-31');

INSERT INTO POSTE VALUES
  ('REC',  'Réception',   'Quai',   NULL),
  ('PREP', 'Préparation', 'Stock',  NULL),
  ('EXP',  'Expédition',  'Quai',   NULL),
  ('CAR',  'Cariste',     'Stock',  'CACES3');

INSERT INTO AFFECTER VALUES
  ('E101', '2026-10-26', 'REC', 8),  ('E101', '2026-10-27', 'REC', 8),
  ('E101', '2026-10-28', 'PREP', 8), ('E101', '2026-10-29', 'PREP', 8),
  ('E101', '2026-10-31', 'REC', 8),
  ('E102', '2026-10-26', 'PREP', 8), ('E102', '2026-10-27', 'PREP', 8),
  ('E102', '2026-10-28', 'PREP', 8), ('E102', '2026-10-29', 'EXP', 8),
  ('E102', '2026-10-30', 'EXP', 8),
  ('E115', '2026-10-26', 'EXP', 8),  ('E115', '2026-10-28', 'REC', 8),
  ('E115', '2026-10-29', 'REC', 8),  ('E115', '2026-10-30', 'PREP', 8),
  ('E115', '2026-10-31', 'PREP', 8),
  ('E120', '2026-10-26', 'CAR', 8),  ('E120', '2026-10-27', 'CAR', 8),
  ('E120', '2026-10-28', 'EXP', 8),  ('E120', '2026-10-30', 'CAR', 8),
  ('E120', '2026-10-31', 'EXP', 8);

-- Planning de E120 en semaine 44 (attendu : 5 affectations)
SELECT A.DateJour, A.CodePoste, P.LibPoste, A.NbHeures
FROM AFFECTER A
JOIN POSTE P ON P.CodePoste = A.CodePoste
WHERE A.Matricule = 'E120'
  AND A.DateJour >= '2026-10-26' AND A.DateJour < '2026-11-02'
ORDER BY A.DateJour;

-- Effectif par poste et par jour
SELECT A.DateJour, A.CodePoste, COUNT(*) AS Effectif
FROM AFFECTER A
GROUP BY A.DateJour, A.CodePoste
ORDER BY A.DateJour, A.CodePoste;

-- Heures planifiées par employé en semaine 44, zéros compris (attendu : 40 h chacun, E125 à 0)
SELECT E.Matricule, E.NomEmp, COALESCE(SUM(A.NbHeures), 0) AS Heures
FROM EMPLOYE E
LEFT JOIN AFFECTER A ON A.Matricule = E.Matricule
     AND A.DateJour >= '2026-10-26' AND A.DateJour < '2026-11-02'
GROUP BY E.Matricule, E.NomEmp
ORDER BY E.Matricule;

-- Cas de test de la requête de contrôle : CACES absent (E102 le samedi),
-- CACES périmé (E130), affectation avant embauche (E140)
INSERT INTO EMPLOYE VALUES
  ('E130', 'Cariste ancien', '2015-01-05', 'A'),
  ('E140', 'Recrue',         '2026-10-28', 'A');
INSERT INTO DETENIR VALUES ('E130', 'CACES3', '2020-06-01');
INSERT INTO AFFECTER VALUES
  ('E102', '2026-10-31', 'CAR', 8),
  ('E130', '2026-10-27', 'CAR', 8),
  ('E140', '2026-10-26', 'REC', 8);

-- Requête de contrôle (attendu : E102 et E130 non habilités, E140 avant embauche ; E120 accepté)
SELECT A.Matricule, A.DateJour, A.CodePoste,
       'habilitation absente ou périmée' AS Anomalie
FROM AFFECTER A
JOIN POSTE P ON P.CodePoste = A.CodePoste
WHERE A.DateJour >= '2026-10-26' AND A.DateJour < '2026-11-02'
  AND P.CodeHab IS NOT NULL
  AND NOT EXISTS (
    SELECT 1
    FROM DETENIR D
    JOIN HABILITATION H ON H.CodeHab = D.CodeHab
    WHERE D.Matricule = A.Matricule
      AND D.CodeHab = P.CodeHab
      AND D.DateObtention <= A.DateJour
      AND D.DateObtention + H.DureeValid * INTERVAL '1 year' > A.DateJour)
UNION ALL
SELECT A.Matricule, A.DateJour, A.CodePoste, 'affectation avant embauche'
FROM AFFECTER A
JOIN EMPLOYE E ON E.Matricule = A.Matricule
WHERE A.DateJour >= '2026-10-26' AND A.DateJour < '2026-11-02'
  AND A.DateJour < E.DateEmbauche;
