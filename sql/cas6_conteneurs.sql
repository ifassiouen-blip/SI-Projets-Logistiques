-- =====================================================================
-- Cas 6 : terminal à conteneurs.
-- MLD de l'étape 4 et requêtes du corrigé. Le conteneur ATLU4821074 vient
-- du livre ; MSCU1234565, l'escale 26-425 et les occupations erronées sont
-- ajoutés pour tester les requêtes. Données fictives.
-- La requête « plus de 7 jours » dépend de la date du jour (CURRENT_TIMESTAMP).
-- =====================================================================

CREATE TABLE ARMATEUR (
  CodeArm  VARCHAR(4)  PRIMARY KEY,
  NomArm   VARCHAR(40),
  Pays     VARCHAR(30)
);

CREATE TABLE CONTENEUR (
  NumCont   CHAR(11)    PRIMARY KEY,
  TypeCont  VARCHAR(15) CHECK (TypeCont IN ('20 pieds', '40 pieds', '40 pieds HC', 'frigorifique')),
  Tare      INTEGER     CHECK (Tare > 0),
  CodeArm   VARCHAR(4)  NOT NULL REFERENCES ARMATEUR(CodeArm)
);

CREATE TABLE NAVIRE (
  NumOMI     CHAR(7)     PRIMARY KEY,
  NomNavire  VARCHAR(40),
  Pavillon   VARCHAR(30)
);

CREATE TABLE ESCALE (
  NumEscale  VARCHAR(8) PRIMARY KEY,
  DateArr    DATE       NOT NULL,
  DateDep    DATE,
  Quai       VARCHAR(5),
  NumOMI     CHAR(7)    NOT NULL REFERENCES NAVIRE(NumOMI),
  CHECK (DateDep >= DateArr)
);

CREATE TABLE MANUTENTIONNER (
  NumCont       CHAR(11)    REFERENCES CONTENEUR(NumCont),
  NumEscale     VARCHAR(8)  REFERENCES ESCALE(NumEscale),
  Sens          VARCHAR(13) NOT NULL CHECK (Sens IN ('débarquement', 'embarquement')),
  DateHeureMvt  TIMESTAMP   NOT NULL,
  PRIMARY KEY (NumCont, NumEscale)
);

CREATE TABLE EMPLACEMENT (
  CodeEmpl  VARCHAR(12) PRIMARY KEY,
  Bloc      VARCHAR(3)  NOT NULL,
  Travee    CHAR(2)     NOT NULL,
  Rangee    CHAR(2)     NOT NULL,
  Niveau    INTEGER     NOT NULL CHECK (Niveau BETWEEN 1 AND 6),
  UNIQUE (Bloc, Travee, Rangee, Niveau)
);

CREATE TABLE OCCUPER (
  NumCont          CHAR(11)    REFERENCES CONTENEUR(NumCont),
  DateHeureEntree  TIMESTAMP,
  CodeEmpl         VARCHAR(12) NOT NULL REFERENCES EMPLACEMENT(CodeEmpl),
  DateHeureSortie  TIMESTAMP,
  PRIMARY KEY (NumCont, DateHeureEntree),
  UNIQUE (CodeEmpl, DateHeureEntree),
  CHECK (DateHeureSortie > DateHeureEntree)
);

INSERT INTO ARMATEUR VALUES ('ATL', 'Atlantic Lines', 'Pays A'), ('MED', 'Med Shipping', 'Pays B');

INSERT INTO CONTENEUR VALUES
  ('ATLU4821074', '40 pieds HC', 3900, 'ATL'),
  ('MSCU1234565', '20 pieds',    2200, 'MED');

INSERT INTO NAVIRE VALUES ('9300001', 'MV Atlas Star', 'Pavillon A');

INSERT INTO ESCALE VALUES
  ('26-418', '2026-10-21', '2026-10-22', 'Q4', '9300001'),
  ('26-425', '2026-10-28', '2026-10-29', 'Q4', '9300001');

INSERT INTO MANUTENTIONNER VALUES
  ('ATLU4821074', '26-418', 'débarquement', '2026-10-21 09:10');

INSERT INTO EMPLACEMENT VALUES
  ('B3-12-04-2', 'B3', '12', '04', 2),
  ('C1-07-02-1', 'C1', '07', '02', 1),
  ('A2-01-01-1', 'A2', '01', '01', 1),
  ('A2-01-02-1', 'A2', '01', '02', 1);

INSERT INTO OCCUPER VALUES
  ('ATLU4821074', '2026-10-21 14:32', 'B3-12-04-2', '2026-10-23 07:55'),
  ('ATLU4821074', '2026-10-23 08:05', 'C1-07-02-1', NULL),
  -- MSCU1234565 : premier séjour en septembre, puis retour après plus de 24 h
  ('MSCU1234565', '2026-09-01 10:00', 'A2-01-01-1', '2026-09-05 16:00'),
  ('MSCU1234565', '2026-10-20 09:00', 'A2-01-01-1', '2026-10-21 08:00'),
  ('MSCU1234565', '2026-10-21 08:30', 'A2-01-02-1', NULL);

-- Emplacement actuel du conteneur (attendu : C1-07-02-1, entré le 23/10 à 08:05)
SELECT O.CodeEmpl, O.DateHeureEntree
FROM OCCUPER O
WHERE O.NumCont = 'ATLU4821074' AND O.DateHeureSortie IS NULL;

-- Conteneurs présents depuis plus de 7 jours (attendu : début de séjour 21/10 14:32 et 20/10 09:00)
SELECT O.NumCont, MAX(D.DateHeureEntree) AS DebutSejour
FROM OCCUPER O                               -- occupation en cours
JOIN OCCUPER D ON D.NumCont = O.NumCont      -- début de séjour possible
WHERE O.DateHeureSortie IS NULL
  AND NOT EXISTS (                           -- aucune sortie dans les 24 h qui précèdent
    SELECT 1 FROM OCCUPER P
    WHERE P.NumCont = D.NumCont
      AND P.DateHeureSortie <= D.DateHeureEntree
      AND P.DateHeureSortie > D.DateHeureEntree - INTERVAL '24' HOUR)
GROUP BY O.NumCont
HAVING MAX(D.DateHeureEntree) < CURRENT_TIMESTAMP - INTERVAL '7' DAY
ORDER BY O.NumCont;

-- Conteneurs débarqués par escale (attendu : 26-418 : 1 ; 26-425 : 0)
SELECT E.NumEscale, COUNT(M.NumCont) AS NbDebarques
FROM ESCALE E
LEFT JOIN MANUTENTIONNER M
     ON M.NumEscale = E.NumEscale AND M.Sens = 'débarquement'
GROUP BY E.NumEscale
ORDER BY E.NumEscale;

-- Deux occupations erronées, ajoutées pour tester la requête de contrôle :
-- MSCU1234565 posé en C1-07-02-1, déjà occupé, alors qu'il est toujours en A2-01-02-1
INSERT INTO OCCUPER VALUES ('MSCU1234565', '2026-10-25 10:00', 'C1-07-02-1', '2026-10-25 12:00');

-- Requête de contrôle (attendu : deux conteneurs en C1-07-02-1 ; MSCU1234565 à deux endroits)
SELECT 'deux conteneurs au même endroit' AS Anomalie,
       A.CodeEmpl AS Objet, A.NumCont AS Premier, B.NumCont AS Second
FROM OCCUPER A
JOIN OCCUPER B ON B.CodeEmpl = A.CodeEmpl AND A.NumCont < B.NumCont
WHERE (A.DateHeureSortie IS NULL OR A.DateHeureSortie > B.DateHeureEntree)
  AND (B.DateHeureSortie IS NULL OR B.DateHeureSortie > A.DateHeureEntree)
UNION ALL
SELECT 'conteneur à deux endroits', A.NumCont, A.CodeEmpl, B.CodeEmpl
FROM OCCUPER A
JOIN OCCUPER B ON B.NumCont = A.NumCont AND A.DateHeureEntree < B.DateHeureEntree
WHERE A.DateHeureSortie IS NULL OR A.DateHeureSortie > B.DateHeureEntree;
