-- =====================================================================
-- Cas 2 : gammes et ordres de fabrication (AutoParts).
-- MLD de l'étape 4 et requêtes du corrigé. L'OF-2026-0821 vient du livre ;
-- l'OF-2026-0835 (non commencé) et le pointage hors gamme sont ajoutés
-- pour exercer les requêtes. Données fictives.
-- =====================================================================

CREATE TABLE PRODUIT (
  CodeProd  VARCHAR(6)  PRIMARY KEY,
  LibProd   VARCHAR(40),
  Matiere   VARCHAR(20)
);

CREATE TABLE POSTE (
  CodePoste    VARCHAR(3)   PRIMARY KEY,
  LibPoste     VARCHAR(30),
  Capacite     DECIMAL(5,1),
  TauxHoraire  DECIMAL(6,2)
);

CREATE TABLE GAMME (
  CodeProd      VARCHAR(6)   REFERENCES PRODUIT(CodeProd),
  CodePoste     VARCHAR(3)   REFERENCES POSTE(CodePoste),
  Rang          INTEGER      NOT NULL,
  LibOperation  VARCHAR(40),
  TpsUnit       DECIMAL(5,2) NOT NULL CHECK (TpsUnit > 0),
  PRIMARY KEY (CodeProd, CodePoste),
  UNIQUE (CodeProd, Rang)
);

CREATE TABLE ORDRE_FAB (
  NumOF        VARCHAR(12) PRIMARY KEY,
  QteOF        INTEGER     NOT NULL CHECK (QteOF > 0),
  DateLanc     DATE,
  DateFinPrev  DATE,
  Statut       VARCHAR(10) CHECK (Statut IN ('lancé', 'en cours', 'terminé')),
  CodeProd     VARCHAR(6)  NOT NULL REFERENCES PRODUIT(CodeProd),
  CHECK (DateFinPrev >= DateLanc)
);

CREATE TABLE EXECUTER (
  NumOF      VARCHAR(12)  REFERENCES ORDRE_FAB(NumOF),
  CodePoste  VARCHAR(3)   REFERENCES POSTE(CodePoste),
  TempsReel  DECIMAL(6,2) NOT NULL CHECK (TempsReel > 0),
  PRIMARY KEY (NumOF, CodePoste)
);

CREATE TABLE OPERATEUR (
  Matricule  VARCHAR(5)  PRIMARY KEY,
  NomOp      VARCHAR(30)
);

CREATE TABLE QUALIFIER (
  Matricule  VARCHAR(5) REFERENCES OPERATEUR(Matricule),
  CodePoste  VARCHAR(3) REFERENCES POSTE(CodePoste),
  PRIMARY KEY (Matricule, CodePoste)
);

INSERT INTO PRODUIT VALUES
  ('PR-220', 'Support moteur acier', 'Acier'),
  ('PR-310', 'Patte de fixation',    'Acier');

INSERT INTO POSTE VALUES
  ('P01', 'Découpe laser',  70, 95.00),
  ('P04', 'Presse plieuse', 70, 80.00),
  ('P07', 'Soudure robot',  80, 110.00),
  ('P09', 'Peinture',       70, 75.00);

INSERT INTO GAMME VALUES
  ('PR-220', 'P01', 10, 'Découper le flan',   0.8),
  ('PR-220', 'P04', 20, 'Plier à 90°',        1.2),
  ('PR-220', 'P07', 30, 'Souder le renfort',  2.5),
  ('PR-220', 'P09', 40, 'Peindre (époxy)',    0.6),
  ('PR-310', 'P01', 10, 'Découper',           0.5),
  ('PR-310', 'P04', 20, 'Plier',              0.7);

INSERT INTO ORDRE_FAB VALUES
  ('OF-2026-0821', 1200, '2026-10-15', '2026-10-18', 'terminé', 'PR-220'),
  ('OF-2026-0835',  600, '2026-10-20', '2026-10-21', 'lancé',   'PR-310');

INSERT INTO EXECUTER VALUES
  ('OF-2026-0821', 'P01', 18.5),
  ('OF-2026-0821', 'P04', 25.0),
  ('OF-2026-0821', 'P07', 52.0),
  ('OF-2026-0821', 'P09', 13.0);

-- Temps prévu par poste pour l'OF-2026-0821 (attendu : 16, 24, 50, 12)
SELECT G.Rang, G.CodePoste, O.QteOF * G.TpsUnit / 60 AS PrevuH
FROM ORDRE_FAB O
JOIN GAMME G ON G.CodeProd = O.CodeProd
WHERE O.NumOF = 'OF-2026-0821'
ORDER BY G.Rang;

-- Écart par OF, OF non commencés compris (attendu : 102 prévu, 108,5 réel, +6,5)
SELECT O.NumOF, O.Statut,
       SUM(O.QteOF * G.TpsUnit / 60) AS PrevuH,
       COALESCE(SUM(E.TempsReel), 0) AS ReelH,
       SUM(E.TempsReel - O.QteOF * G.TpsUnit / 60) AS EcartH
FROM ORDRE_FAB O
JOIN GAMME G ON G.CodeProd = O.CodeProd
LEFT JOIN EXECUTER E ON E.NumOF = O.NumOF
                    AND E.CodePoste = G.CodePoste
GROUP BY O.NumOF, O.Statut
ORDER BY O.NumOF;

-- Écart par poste pour l'OF-2026-0821 (attendu : P01 +2,5 ; P07 +2 ; P04 +1 ; P09 +1)
SELECT G.CodePoste,
       O.QteOF * G.TpsUnit / 60 AS PrevuH,
       E.TempsReel,
       E.TempsReel - O.QteOF * G.TpsUnit / 60 AS EcartH
FROM ORDRE_FAB O
JOIN GAMME G ON G.CodeProd = O.CodeProd
JOIN EXECUTER E ON E.NumOF = O.NumOF
               AND E.CodePoste = G.CodePoste
WHERE O.NumOF = 'OF-2026-0821'
ORDER BY EcartH DESC;

-- Pointage hors gamme, ajouté pour tester le contrôle de RG8
INSERT INTO EXECUTER VALUES ('OF-2026-0835', 'P09', 2.0);

-- Requête de contrôle RG8 (attendu : OF-2026-0835 sur P09)
SELECT E.NumOF, E.CodePoste, E.TempsReel
FROM EXECUTER E
JOIN ORDRE_FAB O ON O.NumOF = E.NumOF
WHERE NOT EXISTS (SELECT 1 FROM GAMME G
                  WHERE G.CodeProd = O.CodeProd
                    AND G.CodePoste = E.CodePoste);
