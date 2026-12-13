"""Génère les plannings des six cas projet au format XML de MS Project (MSPDI).

Ce format s'ouvre dans MS Project (Fichier > Ouvrir, type « Format XML »)
et dans ProjectLibre. Chaque fichier contient le planning de départ du cas,
tel que l'énoncé le décrit : tâches, durées, liaisons, calendrier et,
selon le cas, ressources, affectations, coûts et planification de référence.

Les dates sont calculées ici (calcul au plus tôt) et contrôlées contre les
résultats du corrigé ; MS Project les recalcule de toute façon à l'ouverture.

    python outils/generer_plannings.py
"""

import datetime as dt
import os
from xml.sax.saxutils import escape

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "..", "ms-project")
DEBUT = dt.date(2027, 1, 4)  # lundi : jour 1 des cas raisonnés en numéros de jour
AUTEUR = "Hassan IFASSIOUEN"
FS, SS, FF = 1, 3, 0  # codes MSPDI des liaisons fin-début, début-début, fin-fin


# ---------------------------------------------------------------- calendrier

def jours_ouvres(chomes, debut=DEBUT, n=200):
    jours, d = [], debut
    while len(jours) < n:
        if d.weekday() < 5 and d not in chomes:
            jours.append(d)
        d += dt.timedelta(days=1)
    return jours


def ts(d, h):
    return f"{d.isoformat()}T{h:02d}:00:00"


def duree(heures):
    entier = int(heures)
    minutes = round((heures - entier) * 60)
    return f"PT{entier}H{minutes}M0S"


# ---------------------------------------------------------------- calcul

def planifier(cas):
    """Calcul au plus tôt en jours ouvrés. Début d'une tâche = indice du jour
    (0 = jour 1, à 8 h) ; fin = indice du lendemain du dernier jour."""
    taches = {t["uid"]: t for t in cas["taches"] if not t.get("phase")}
    fait = {}

    def calc(uid):
        if uid in fait:
            return fait[uid]
        t = taches[uid]
        debut = 0
        for p, typ, decal in t.get("pred", []):
            ps, pf = calc(p)
            if typ == FS:
                debut = max(debut, pf + decal)
            elif typ == SS:
                debut = max(debut, ps + decal)
            elif typ == FF:
                debut = max(debut, pf + decal - t["duree"])
        fait[uid] = (debut, debut + t["duree"])
        return fait[uid]

    for uid in taches:
        calc(uid)
    for t in cas["taches"]:
        if t.get("phase"):
            enfants = [fait[u] for u in t["enfants"]]
            fait[t["uid"]] = (min(e[0] for e in enfants), max(e[1] for e in enfants))
    return fait


def dates(intervalle, jours):
    debut, fin = intervalle
    if fin == debut:  # jalon : posé à la fin de la veille
        j = jours[debut - 1]
        return ts(j, 17), ts(j, 17)
    return ts(jours[debut], 8), ts(jours[fin - 1], 17)


# ---------------------------------------------------------------- XML

def calendrier(cas):
    x = ["<Calendars><Calendar><UID>1</UID><Name>Standard</Name>"
         "<IsBaseCalendar>1</IsBaseCalendar><BaseCalendarUID>-1</BaseCalendarUID><WeekDays>"]
    for jour in range(1, 8):  # 1 = dimanche
        if jour in (1, 7):
            x.append(f"<WeekDay><DayType>{jour}</DayType><DayWorking>0</DayWorking></WeekDay>")
        else:
            x.append(f"<WeekDay><DayType>{jour}</DayType><DayWorking>1</DayWorking><WorkingTimes>"
                     "<WorkingTime><FromTime>08:00:00</FromTime><ToTime>12:00:00</ToTime></WorkingTime>"
                     "<WorkingTime><FromTime>13:00:00</FromTime><ToTime>17:00:00</ToTime></WorkingTime>"
                     "</WorkingTimes></WeekDay>")
    x.append("</WeekDays>")
    if cas.get("chomes"):
        x.append("<Exceptions>")
        for d, nom in cas["chomes"].items():
            x.append(f"<Exception><EnteredByOccurrences>0</EnteredByOccurrences><TimePeriod>"
                     f"<FromDate>{ts(d, 0)}</FromDate><ToDate>{d.isoformat()}T23:59:00</ToDate>"
                     f"</TimePeriod><Occurrences>1</Occurrences><Name>{escape(nom)}</Name>"
                     f"<Type>1</Type><DayWorking>0</DayWorking></Exception>")
        x.append("</Exceptions>")
    x.append("</Calendar></Calendars>")
    return "".join(x)


def cout_affectation(a, ressources, t):
    r = ressources[a["res"]]
    if r["type"] == 0:  # matériel : coût = quantité × prix unitaire
        return a["unites"] * r["taux"]
    heures = t["duree"] * 8 * a["unites"]
    return heures * r["taux"] + r.get("par_utilisation", 0)


def generer(cas):
    chomes = set(cas.get("chomes", {}))
    jours = jours_ouvres(chomes, cas.get("debut", DEBUT))
    plan = planifier(cas)
    ressources = {r["uid"]: r for r in cas.get("ressources", [])}
    affect = cas.get("affectations", [])
    fin_projet = max(f for _, f in plan.values())
    debut_txt, fin_txt = ts(jours[0], 8), ts(jours[fin_projet - 1], 17)
    monnaie = cas.get("monnaie", "€")

    cout_tache = {}
    for t in cas["taches"]:
        if t.get("phase"):
            continue
        c = t.get("cout_fixe", 0)
        for a in affect:
            if a["tache"] == t["uid"]:
                c += cout_affectation(a, ressources, t)
        cout_tache[t["uid"]] = c
    for t in cas["taches"]:
        if t.get("phase"):
            cout_tache[t["uid"]] = sum(cout_tache[u] for u in t["enfants"])

    x = ['<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',
         '<Project xmlns="http://schemas.microsoft.com/project">',
         "<SaveVersion>14</SaveVersion>",
         f"<Name>{escape(cas['fichier'])}</Name>",
         f"<Title>{escape(cas['titre'])}</Title>",
         f"<Company>{escape(cas['societe'])}</Company>",
         f"<Manager>{escape(cas.get('responsable', ''))}</Manager>",
         f"<Author>{AUTEUR}</Author>",
         "<CreationDate>2026-12-13T08:00:00</CreationDate>",
         "<ScheduleFromStart>1</ScheduleFromStart>",
         f"<StartDate>{debut_txt}</StartDate><FinishDate>{fin_txt}</FinishDate>",
         f"<CurrencyDigits>0</CurrencyDigits><CurrencySymbol>{escape(monnaie)}</CurrencySymbol>",
         "<CurrencySymbolPosition>3</CurrencySymbolPosition>",
         "<CalendarUID>1</CalendarUID>",
         "<DefaultStartTime>08:00:00</DefaultStartTime><DefaultFinishTime>17:00:00</DefaultFinishTime>",
         "<MinutesPerDay>480</MinutesPerDay><MinutesPerWeek>2400</MinutesPerWeek><DaysPerMonth>20</DaysPerMonth>",
         "<DefaultTaskType>0</DefaultTaskType><DefaultFixedCostAccrual>2</DefaultFixedCostAccrual>",
         "<DurationFormat>7</DurationFormat><WorkFormat>2</WorkFormat>",
         "<HonorConstraints>1</HonorConstraints>",
         "<NewTasksEffortDriven>0</NewTasksEffortDriven>",
         "<WeekStartDay>1</WeekStartDay>",
         calendrier(cas), "<Tasks>"]

    # tâche récapitulative du projet (UID 0)
    x.append(f"<Task><UID>0</UID><ID>0</ID><Name>{escape(cas['titre'])}</Name><Type>1</Type>"
             f"<IsNull>0</IsNull><WBS>0</WBS><OutlineNumber>0</OutlineNumber><OutlineLevel>0</OutlineLevel>"
             f"<Start>{debut_txt}</Start><Finish>{fin_txt}</Finish>"
             f"<Duration>{duree(fin_projet * 8)}</Duration><DurationFormat>7</DurationFormat>"
             f"<Summary>1</Summary><Notes>{escape(cas['notes'])}</Notes></Task>")

    wbs, num_phase, num_dans_phase = {}, 0, 0
    for i, t in enumerate(cas["taches"], start=1):
        if t.get("phase"):
            num_phase += 1
            num_dans_phase = 0
            wbs[t["uid"]] = (str(num_phase), 1)
        elif cas.get("phases"):
            num_dans_phase += 1
            wbs[t["uid"]] = (f"{num_phase}.{num_dans_phase}", 2)
        else:
            wbs[t["uid"]] = (str(i), 1)
        code, niveau = wbs[t["uid"]]
        debut, fin = dates(plan[t["uid"]], jours)
        d = plan[t["uid"]][1] - plan[t["uid"]][0]
        travail = sum(t["duree"] * 8 * a["unites"] for a in affect
                      if a["tache"] == t["uid"] and ressources[a["res"]]["type"] == 1)
        if t.get("phase"):
            travail = sum(tt["duree"] * 8 * a["unites"] for tt in cas["taches"] if tt["uid"] in t["enfants"]
                          for a in affect if a["tache"] == tt["uid"] and ressources[a["res"]]["type"] == 1)
        y = [f"<Task><UID>{t['uid']}</UID><ID>{i}</ID><Name>{escape(t['nom'])}</Name>",
             f"<Type>{t.get('type', 0)}</Type><IsNull>0</IsNull>",
             "<CreateDate>2026-12-13T08:00:00</CreateDate>",
             f"<WBS>{code}</WBS><OutlineNumber>{code}</OutlineNumber><OutlineLevel>{niveau}</OutlineLevel>",
             "<Priority>500</Priority>",
             f"<Start>{debut}</Start><Finish>{fin}</Finish>",
             f"<Duration>{duree(d * 8)}</Duration><DurationFormat>7</DurationFormat>",
             f"<Work>{duree(travail)}</Work>",
             "<EffortDriven>0</EffortDriven><Estimated>0</Estimated>",
             f"<Milestone>{1 if d == 0 and not t.get('phase') else 0}</Milestone>",
             f"<Summary>{1 if t.get('phase') else 0}</Summary>",
             f"<FixedCost>{t.get('cout_fixe', 0)}</FixedCost><FixedCostAccrual>2</FixedCostAccrual>",
             "<PercentComplete>0</PercentComplete>",
             f"<Cost>{cout_tache[t['uid']]:g}</Cost>",
             "<ConstraintType>0</ConstraintType><CalendarUID>-1</CalendarUID>"]
        if t.get("echeance"):
            y.append(f"<Deadline>{ts(jours[t['echeance'] - 1], 17)}</Deadline>")
        for p, typ, decal in t.get("pred", []):
            y.append(f"<PredecessorLink><PredecessorUID>{p}</PredecessorUID><Type>{typ}</Type>"
                     f"<CrossProject>0</CrossProject><LinkLag>{decal * 4800}</LinkLag>"
                     f"<LagFormat>7</LagFormat></PredecessorLink>")
        if cas.get("reference"):
            y.append(f"<Baseline><Number>0</Number><Start>{debut}</Start><Finish>{fin}</Finish>"
                     f"<Duration>{duree(d * 8)}</Duration><DurationFormat>7</DurationFormat>"
                     f"<Work>{duree(travail)}</Work><Cost>{cout_tache[t['uid']]:g}</Cost></Baseline>")
        y.append("</Task>")
        x.append("".join(y))
    x.append("</Tasks>")

    if ressources:
        x.append("<Resources>")
        for n, r in enumerate(cas["ressources"], start=1):
            y = [f"<Resource><UID>{r['uid']}</UID><ID>{n}</ID><Name>{escape(r['nom'])}</Name>",
                 f"<Type>{r['type']}</Type><IsNull>0</IsNull>"]
            if r["type"] == 0:
                y.append(f"<MaterialLabel>{escape(r['etiquette'])}</MaterialLabel>")
            else:
                y.append(f"<MaxUnits>{r.get('max', 1):g}</MaxUnits>")
            y.append(f"<StandardRate>{r.get('taux', 0)}</StandardRate>"
                     f"<StandardRateFormat>{2 if r['type'] == 1 else 7}</StandardRateFormat>")
            if r.get("taux_sup"):
                y.append(f"<OvertimeRate>{r['taux_sup']}</OvertimeRate><OvertimeRateFormat>2</OvertimeRateFormat>")
            if r.get("par_utilisation"):
                y.append(f"<CostPerUse>{r['par_utilisation']}</CostPerUse>")
            if r["type"] == 1:
                y.append("<CalendarUID>-1</CalendarUID>")
            y.append("</Resource>")
            x.append("".join(y))
        x.append("</Resources><Assignments>")
        for n, a in enumerate(affect, start=1):
            t = next(tt for tt in cas["taches"] if tt["uid"] == a["tache"])
            r = ressources[a["res"]]
            debut, fin = dates(plan[t["uid"]], jours)
            travail = a["unites"] if r["type"] == 0 else t["duree"] * 8 * a["unites"]
            x.append(f"<Assignment><UID>{n}</UID><TaskUID>{a['tache']}</TaskUID>"
                     f"<ResourceUID>{a['res']}</ResourceUID>"
                     f"<Cost>{cout_affectation(a, ressources, t):g}</Cost><Finish>{fin}</Finish>"
                     f"<RemainingWork>{duree(travail)}</RemainingWork>"
                     f"<Start>{debut}</Start><Units>{a['unites']:g}</Units>"
                     f"<Work>{duree(travail)}</Work></Assignment>")
        x.append("</Assignments>")
    x.append("</Project>")
    return "\n".join(x), plan, jours, cout_tache


# ---------------------------------------------------------------- les six cas

def t(uid, nom, duree_j, pred=(), **k):
    return dict(uid=uid, nom=nom, duree=duree_j, pred=list(pred), **k)


CAS = [
    dict(
        fichier="cas_projet1_zone_picking", titre="Réaménagement de la zone de picking",
        societe="LogiNord", responsable="Responsable logistique",
        notes="Cas projet 1. Objectif : réaménager la zone de préparation de commandes. "
              "Début le lundi 4 janvier 2027 ; entrepôt fermé le 11 janvier pour inventaire ; "
              "mise en service exigée au plus tard le vendredi 26 février 2027.",
        chomes={dt.date(2027, 1, 11): "Inventaire"},
        taches=[
            t(1, "Relevé de l'existant", 3),
            t(2, "Conception du nouveau plan d'implantation", 5, [(1, FS, 0)]),
            t(3, "Commande des racks", 2, [(2, FS, 0)]),
            t(4, "Démontage de l'ancienne zone", 4, [(3, FS, 0)]),
            t(5, "Montage des racks", 6, [(4, FS, 0)]),
            t(6, "Étiquetage des emplacements et paramétrage du WMS", 3, [(5, FS, 0)]),
            t(7, "Mise en service de la zone", 0, [(6, FS, 0)]),
        ],
    ),
    dict(
        fichier="cas_projet2_demenagement_magasin", titre="Déménagement du magasin de pièces de rechange",
        societe="MécaSud", responsable="Responsable du magasin",
        notes="Cas projet 2. Le magasin ferme le premier jour du conditionnement (F) et rouvre au jalon K.",
        phases=True,
        taches=[
            dict(uid=100, nom="Préparation", duree=0, phase=True, enfants=[1, 2, 3]),
            t(1, "A. Inventaire et codification des articles", 6),
            t(2, "B. Plan d'implantation du nouveau magasin", 4),
            t(3, "C. Commande des emballages et chariots", 3, [(2, FS, 0)]),
            dict(uid=200, nom="Transfert", duree=0, phase=True, enfants=[4, 5, 6, 7]),
            t(4, "D. Préparation du nouveau local (nettoyage, marquage au sol)", 5, [(2, FS, 0)]),
            t(5, "E. Montage des rayonnages", 7, [(4, FS, 0)]),
            t(6, "F. Conditionnement des articles", 5, [(1, FS, 0), (3, FS, 0)]),
            t(7, "G. Transport et rangement", 4, [(5, FS, 0), (6, FS, 0)]),
            dict(uid=300, nom="Démarrage", duree=0, phase=True, enfants=[8, 9, 10, 11]),
            t(8, "H. Mise à jour des emplacements dans l'ERP", 3, [(7, FS, 0)]),
            t(9, "I. Formation des magasiniers", 2, [(5, FS, 0)]),
            t(10, "J. Inventaire de contrôle", 2, [(8, FS, 0)]),
            t(11, "K. Réouverture du magasin", 0, [(9, FS, 0), (10, FS, 0)]),
        ],
    ),
    dict(
        fichier="cas_projet3_convoyeur", titre="Installation d'un convoyeur entre deux ateliers",
        societe="AgroBox", responsable="Responsable travaux neufs",
        notes="Cas projet 3. Mise en service attendue au plus tard à la fin du jour 30 "
              "(échéance posée sur le jalon 9). Le jour 1 est le lundi 4 janvier 2027.",
        taches=[
            t(1, "Génie civil (fondations des supports)", 6),
            t(2, "Montage de la structure", 8, [(1, FS, 3)]),
            t(3, "Câblage électrique", 6, [(2, SS, 3)]),
            t(4, "Pose des bandes et des rouleaux", 5, [(2, FS, 0)]),
            t(5, "Programmation de l'automate", 5, [(3, FF, 1)]),
            t(6, "Essais à vide", 3, [(4, FS, 0), (5, FS, 0)]),
            t(7, "Rédaction des consignes de sécurité", 4, [(6, FS, -2)]),
            t(8, "Formation des opérateurs", 2, [(7, FS, 0)]),
            t(9, "Mise en service", 0, [(6, FS, 0), (8, FS, 0)], echeance=30),
        ],
    ),
    dict(
        fichier="cas_projet4_cellule_usinage", titre="Implantation d'une cellule d'usinage",
        societe="TechnoPièces", responsable="Ingénieur méthodes", monnaie="UM",
        notes="Cas projet 4. Montants en unités monétaires (UM). Tâches en capacité fixe, "
              "sans pilotage par l'effort.",
        ressources=[
            dict(uid=1, nom="Ingénieur méthodes", type=1, max=1, taux=220),
            dict(uid=2, nom="Technicien", type=1, max=2, taux=110, taux_sup=140),
            dict(uid=3, nom="Électricien", type=1, max=1, taux=95, par_utilisation=300),
            dict(uid=4, nom="Cariste", type=1, max=1, taux=70),
            dict(uid=5, nom="Câble électrique", type=0, etiquette="m", taux=35),
            dict(uid=6, nom="Huile de coupe", type=0, etiquette="L", taux=60),
        ],
        taches=[
            t(1, "T1. Étude d'implantation", 5),
            t(2, "T2. Achat du centre d'usinage", 3, [(1, FS, 0)], cout_fixe=850000),
            t(3, "T3. Préparation du sol (dalle, ancrages)", 4, [(1, FS, 0)]),
            t(4, "T4. Transport et mise en place", 2, [(2, FS, 0), (3, FS, 0)], cout_fixe=12000),
            t(5, "T5. Raccordement électrique", 3, [(4, FS, 0)]),
            t(6, "T6. Réglages et premiers essais", 4, [(5, FS, 0)]),
        ],
        affectations=[
            dict(tache=1, res=1, unites=1), dict(tache=2, res=1, unites=0.5),
            dict(tache=3, res=2, unites=2),
            dict(tache=4, res=4, unites=1), dict(tache=4, res=2, unites=1),
            dict(tache=5, res=3, unites=1), dict(tache=5, res=5, unites=150),
            dict(tache=6, res=2, unites=1), dict(tache=6, res=1, unites=0.5), dict(tache=6, res=6, unites=40),
        ],
    ),
    dict(
        fichier="cas_projet5_chantier_5s", titre="Chantier 5S au magasin central",
        societe="DistriCasa", responsable="Responsable du magasin central",
        notes="Cas projet 5. Planning non nivelé : le magasinier et le cariste sont surutilisés. "
              "Enregistrez une copie avant de lancer le nivellement.",
        ressources=[
            dict(uid=1, nom="Magasinier", type=1, max=1, taux=0),
            dict(uid=2, nom="Cariste", type=1, max=1, taux=0),
        ],
        taches=[
            t(1, "A. Tri des articles (éliminer l'inutile)", 4),
            t(2, "B. Nettoyage des allées", 3),
            t(3, "C. Marquage au sol", 2, [(2, FS, 0)]),
            t(4, "D. Rangement des emplacements", 5, [(1, FS, 0), (3, FS, 0)]),
            t(5, "E. Étiquetage des emplacements", 2, [(1, FS, 0)]),
            t(6, "F. Audit 5S", 1, [(4, FS, 0), (5, FS, 0)]),
        ],
        affectations=[
            dict(tache=1, res=1, unites=1), dict(tache=2, res=1, unites=1),
            dict(tache=3, res=2, unites=1), dict(tache=4, res=1, unites=1),
            dict(tache=5, res=2, unites=1),
        ],
    ),
    dict(
        fichier="cas_projet6_code_barres", titre="Déploiement du code-barres en réception",
        societe="RifLog", responsable="Chef de projet", monnaie="UM", reference=True,
        notes="Cas projet 6. Planification de référence enregistrée. Budget de chaque tâche "
              "saisi en coût fixe, réparti uniformément sur sa durée. L'avancement au jour 20 "
              "reste à saisir.",
        taches=[
            t(1, "T1. Analyse du besoin", 5, cout_fixe=20000),
            t(2, "T2. Choix du fournisseur et commande", 5, [(1, FS, 0)], cout_fixe=15000),
            t(3, "T3. Paramétrage du logiciel", 10, [(2, FS, 0)], cout_fixe=60000),
            t(4, "T4. Installation des terminaux", 8, [(2, FS, 0)], cout_fixe=40000),
            t(5, "T5. Formation des réceptionnaires", 5, [(3, FS, 0), (4, FS, 0)], cout_fixe=25000),
            t(6, "T6. Démarrage et tests", 5, [(5, FS, 0)], cout_fixe=30000),
        ],
    ),
    dict(
        fichier="synthese_atlas_hub", titre="Ouverture de la plateforme Atlas Hub",
        societe="Atlas Hub", responsable="Chef de projet", monnaie="UM", phases=True,
        debut=dt.date(2027, 3, 1),
        notes="Projet de synthèse Atlas Hub. Début le lundi 1er mars 2027 ; entreprise fermée le "
              "15 mars (inventaire) et le 9 avril 2027 (pont). Ouverture exigée au plus tard le "
              "vendredi 30 avril 2027 (échéance posée sur le jalon 6.2). Montants en UM. "
              "Le comité de pilotage (tâche répétitive) reste à créer.",
        chomes={dt.date(2027, 3, 15): "Inventaire", dt.date(2027, 4, 9): "Pont"},
        ressources=[
            dict(uid=1, nom="Chef de projet", type=1, max=1, taux=250),
            dict(uid=2, nom="Ingénieur logistique", type=1, max=1, taux=200),
            dict(uid=3, nom="Consultant WMS", type=1, max=1, taux=450),
            dict(uid=4, nom="Technicien", type=1, max=1, taux=110),
            dict(uid=5, nom="Électricien", type=1, max=2, taux=95),
            dict(uid=6, nom="Acheteur", type=1, max=1, taux=150),
            dict(uid=7, nom="Formateur externe", type=1, max=1, taux=180),
        ],
        taches=[
            dict(uid=100, nom="Lancement", duree=0, phase=True, enfants=[11, 12]),
            t(11, "Réunion de lancement", 1),
            t(12, "Cahier des charges", 5, [(11, FS, 0)]),
            dict(uid=200, nom="Bâtiment", duree=0, phase=True, enfants=[21, 22, 23]),
            t(21, "Travaux d'aménagement (quais, sol)", 15, [(12, FS, 0)], cout_fixe=420000),
            t(22, "Portes sectionnelles et niveleurs de quai", 6, [(21, SS, 8)], cout_fixe=180000),
            t(23, "Éclairage et sécurité incendie", 8, [(21, FF, 2)]),
            dict(uid=300, nom="Équipements", duree=0, phase=True, enfants=[31, 32, 33]),
            t(31, "Achat des chariots et transpalettes", 4, [(12, FS, 0)], cout_fixe=260000),
            t(32, "Livraison des équipements", 10, [(31, FS, 0)]),
            t(33, "Réception et contrôle des équipements", 2, [(32, FS, 0), (21, FS, 0)]),
            dict(uid=400, nom="Système d'information", duree=0, phase=True, enfants=[41, 42, 43]),
            t(41, "Paramétrage du WMS", 12, [(12, FS, 0)]),
            t(42, "Interfaçage ERP–WMS", 6, [(41, FS, 0)]),
            t(43, "Tests du WMS", 4, [(42, FS, 0), (33, FS, 0)]),
            dict(uid=500, nom="Personnel", duree=0, phase=True, enfants=[51, 52]),
            t(51, "Recrutement des caristes", 15, [(12, FS, 0)]),
            t(52, "Formation des caristes (conduite et WMS)", 5, [(51, FS, 0), (43, FS, -2)]),
            dict(uid=600, nom="Démarrage", duree=0, phase=True, enfants=[61, 62]),
            t(61, "Marche à blanc", 3, [(52, FS, 0), (22, FS, 0), (23, FS, 0)]),
            t(62, "Ouverture de la plateforme", 0, [(61, FS, 0)], echeance=43),
        ],
        affectations=[
            dict(tache=11, res=1, unites=1), dict(tache=11, res=2, unites=1),
            dict(tache=12, res=1, unites=1), dict(tache=12, res=2, unites=1),
            dict(tache=22, res=4, unites=1), dict(tache=23, res=5, unites=2),
            dict(tache=31, res=6, unites=1), dict(tache=33, res=4, unites=1),
            dict(tache=41, res=2, unites=1), dict(tache=41, res=3, unites=1),
            dict(tache=42, res=3, unites=1),
            dict(tache=43, res=2, unites=1), dict(tache=43, res=3, unites=0.5),
            dict(tache=51, res=1, unites=0.25), dict(tache=52, res=2, unites=0.5),
            dict(tache=61, res=1, unites=1), dict(tache=61, res=2, unites=1),
        ],
    ),
]


def main():
    os.makedirs(SORTIE, exist_ok=True)
    resultats = {}
    for cas in CAS:
        xml, plan, jours, couts = generer(cas)
        chemin = os.path.join(SORTIE, cas["fichier"] + ".xml")
        with open(chemin, "w", encoding="utf-8", newline="\n") as f:
            f.write(xml + "\n")
        resultats[cas["fichier"]] = (plan, jours, couts)
        print("écrit :", os.path.relpath(chemin, os.path.join(ICI, "..")))
    return resultats


# ---------------------------------------------------------------- contrôle

# Jours de début et de fin annoncés par les corrigés du livre (numéros de jour)
ATTENDU = {
    "cas_projet2_demenagement_magasin": {1: (1, 6), 2: (1, 4), 3: (5, 7), 4: (5, 9), 5: (10, 16),
                                         6: (8, 12), 7: (17, 20), 8: (21, 23), 9: (17, 18), 10: (24, 25)},
    "cas_projet3_convoyeur": {1: (1, 6), 2: (10, 17), 3: (13, 18), 4: (18, 22), 5: (15, 19),
                              6: (23, 25), 7: (24, 27), 8: (28, 29)},
    "cas_projet5_chantier_5s": {1: (1, 4), 2: (1, 3), 3: (4, 5), 4: (6, 10), 5: (5, 6), 6: (11, 11)},
    "cas_projet6_code_barres": {1: (1, 5), 2: (6, 10), 3: (11, 20), 4: (11, 18), 5: (21, 25), 6: (26, 30)},
}
CAS1 = {1: ("04/01", "06/01"), 2: ("07/01", "14/01"), 3: ("15/01", "18/01"), 4: ("19/01", "22/01"),
        5: ("25/01", "01/02"), 6: ("02/02", "04/02")}
ATLAS = {11: (1, 1), 12: (2, 6), 21: (7, 21), 22: (15, 20), 23: (16, 23), 31: (7, 10), 32: (11, 20),
         33: (22, 23), 41: (7, 18), 42: (19, 24), 43: (25, 28), 51: (7, 21), 52: (27, 31), 61: (32, 34),
         62: (35, 34)}  # jalon : fin du jour 34
COUTS4 = {1: 8800, 2: 852640, 3: 7040, 4: 14880, 5: 7830, 6: 9440}


def controler(resultats):
    ecarts = []
    plan, jours, _ = resultats["cas_projet1_zone_picking"]
    for uid, (debut, fin) in CAS1.items():
        s, f = plan[uid]
        if (jours[s].strftime("%d/%m"), jours[f - 1].strftime("%d/%m")) != (debut, fin):
            ecarts.append(f"cas projet 1, tâche {uid}")
    for fichier, attendu in ATTENDU.items():
        plan = resultats[fichier][0]
        for uid, jf in attendu.items():
            if (plan[uid][0] + 1, plan[uid][1]) != jf:
                ecarts.append(f"{fichier}, tâche {uid}")
    if resultats["cas_projet3_convoyeur"][0][9][1] != 29:
        ecarts.append("cas projet 3, mise en service")
    couts = resultats["cas_projet4_cellule_usinage"][2]
    ecarts += [f"cas projet 4, coût de T{u}" for u, v in COUTS4.items() if couts[u] != v]
    if sum(couts.values()) != 900630:
        ecarts.append("cas projet 4, budget total")
    plan, jours, couts = resultats["synthese_atlas_hub"]
    ecarts += [f"Atlas Hub, tâche {u}" for u, jf in ATLAS.items() if (plan[u][0] + 1, plan[u][1]) != jf]
    if sum(couts[t["uid"]] for t in CAS[-1]["taches"] if not t.get("phase")) != 1025500:
        ecarts.append("Atlas Hub, budget total")
    if jours[42].isoformat() != "2027-04-30":
        ecarts.append("Atlas Hub, échéance au jour 43")
    if sum(resultats["cas_projet6_code_barres"][2].values()) != 190000:
        ecarts.append("cas projet 6, budget total")
    print("contrôle contre les corrigés :", "conforme" if not ecarts else "ÉCARTS " + ", ".join(ecarts))
    return not ecarts


if __name__ == "__main__":
    raise SystemExit(0 if controler(main()) else 1)
