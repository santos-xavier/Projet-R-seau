# Système de vote à distance

## 1. Présentation du projet

Ce projet a été réalisé dans le cadre du module Systèmes et Réseaux de Licence 3 Informatique à l'Université de Bourgogne.

Il consiste à développer un système de vote à distance permettant à plusieurs utilisateurs de créer, consulter et participer à des votes depuis un terminal, à travers une connexion SSH.

Le système repose principalement sur des scripts Bash et AWK, sans utilisation de base de données.

## 2. Fonctionnalités

- Création de votes à choix unique ou multiple.
- Consultation et recherche des votes.
- Participation aux votes à distance.
- Modification d'une réponse avant la clôture.
- Modification et suppression des votes par leur auteur.
- Clôture manuelle ou expiration automatique des votes.
- Affichage des résultats sous forme d'histogrammes.
- Génération de rapports statistiques au format PDF.
- Journalisation des activités des utilisateurs.
- Gestion des accès simultanés.
- Authentification des utilisateurs via SSH.

## 3. Technologies utilisées

| Technologie | Utilisation |
|---|---|
| Bash | Programmation et gestion des commandes |
| AWK | Traitement des données et calcul des statistiques |
| Linux | Environnement d'exécution |
| SSH | Connexion distante des utilisateurs |
| flock | Gestion des accès concurrents |
| sudoers | Gestion des autorisations |
| LaTeX | Génération des rapports PDF |
| Git et GitHub | Gestion des versions du projet |

## 4. Architecture du projet

```text
Systeme de Vote/
├── runvote
├── utils.sh
├── README.md
├── modules/
│   ├── newvote.sh
│   ├── catvote.sh
│   ├── lsvote.sh
│   ├── repvote.sh
│   ├── closevote.sh
│   ├── editvote.sh
│   ├── rmvote.sh
│   ├── resultvote.sh
│   ├── statvote.sh
│   ├── sysvote.sh
│   └── log.sh
├── awk/
│   ├── resultats.awk
│   └── statistiques.awk
├── data/
│   ├── votes/
│   ├── users/
│   ├── logs/
│   ├── index
│   ├── next_id
│   ├── next_id.lock
│   └── votes.lock
└── rapports/
```

### Description des composants

- `runvote` : programme principal et interpréteur des commandes.
- `utils.sh` : fonctions communes aux différents modules.
- `modules/` : implémentation des commandes du système.
- `awk/` : scripts de calcul des résultats et des statistiques.
- `data/` : stockage des votes, des index et des journaux.
- `rapports/` : stockage des rapports PDF générés.

## 5. Prérequis

Le système nécessite une distribution Linux disposant des outils suivants :

- Bash
- AWK
- flock
- OpenSSH Server
- sudo
- Git
- LaTeX

Sur une distribution Debian, Ubuntu ou Kali Linux :

```bash
sudo apt update
sudo apt install bash gawk util-linux openssh-server sudo git texlive-latex-base
```

## 6. Installation et lancement local

Cloner le dépôt GitHub :

```bash
git clone https://github.com/santos-xavier/Projet-R-seau.git
```

Accéder au projet :

```bash
cd "Projet-R-seau/Systeme de Vote"
```

Donner les droits d'exécution au programme principal :

```bash
chmod +x runvote
```

Lancer le programme :

```bash
./runvote
```

## 7. Fonctionnement en réseau

Le système utilise une architecture client-serveur.

```text
Client 1 ───── SSH ─────┐
                        │
Client 2 ───── SSH ─────┼── Serveur Linux
                        │   ├── runvote
Client 3 ───── SSH ─────┘   ├── Données
                            ├── Journaux
                            └── Rapports PDF
```

Le serveur centralise les données et exécute les commandes des utilisateurs.

Dans l'environnement de démonstration, le programme est déployé dans :

```text
/opt/runvote/
```

Les utilisateurs autorisés se connectent avec leur propre compte Linux :

```bash
ssh utilisateur@adresse_ip_du_serveur
```

Une fois authentifiés, ils accèdent directement à l'interface du système de vote grâce à la directive `ForceCommand` du serveur SSH.

La configuration du serveur SSH, des comptes utilisateurs, du compte de service et des permissions doit être réalisée avant l'utilisation distante.

## 8. Commandes disponibles

| Commande | Description |
|---|---|
| `help` | Afficher les commandes disponibles |
| `newvote` | Créer un nouveau vote |
| `catvote <id\|nom>` | Consulter un vote |
| `lsvote [motif]` | Lister ou rechercher des votes |
| `repvote <id\|nom> <choix>` | Participer à un vote |
| `repvote -m <id\|nom> <choix>` | Modifier sa réponse |
| `closevote <id\|nom>` | Clôturer un vote |
| `editvote <id\|nom>` | Modifier un vote |
| `rmvote <id\|nom>` | Supprimer un vote |
| `resultvote <id\|nom>` | Afficher les résultats |
| `statvote <idvote\|user>` | Générer un rapport statistique |
| `sysvote` | Générer un rapport global |
| `exit` | Quitter le programme |

### Exemples d'utilisation

Créer un vote :

```bash
newvote
```

Afficher les votes disponibles :

```bash
lsvote
```

Consulter un vote nommé langage :

```bash
catvote langage
```

Participer à un vote :

```bash
repvote langage 2
```

Participer à un vote à choix multiple :

```bash
repvote langage 1 3
```

Modifier sa réponse :

```bash
repvote -m langage 3
```

Afficher les résultats :

```bash
resultvote langage
```

Générer des statistiques sur une période :

```bash
statvote 1 2026-12-01 2026-12-31
```

Générer un rapport global :

```bash
sysvote
```

## 9. Stockage des données

Les données sont enregistrées dans des fichiers texte structurés.

Chaque vote possède un fichier contenant ses métadonnées, ses propositions et les réponses des participants.

Exemple :

```text
id=1
nom=langage
auteur=test
question=Quel est votre langage prefere ?
multi=0
creation=1797350400
fin=1801267200
statut=ouvert

[PROPOSITIONS]
1|Java
2|Python
3|C

[REPONSES]
test|1
votant2|2
votant3|2
```

Les dates sont enregistrées sous forme de timestamps Unix.

Un fichier d'index permet de retrouver un vote à partir de son identifiant ou de son nom.

## 10. Sécurité et gestion des accès

Plusieurs mécanismes de protection ont été mis en place :

- Authentification individuelle via SSH.
- Identification des utilisateurs à partir de leur compte Linux.
- Utilisation d'un compte de service dédié nommé `voteservice`.
- Utilisation d'un groupe d'utilisateurs nommé `votants`.
- Protection des fichiers de données contre les accès directs.
- Restriction des commandes autorisées avec sudoers.
- Lancement automatique du programme avec SSH ForceCommand.
- Désactivation des redirections SSH pour les votants.
- Vérification des droits de l'auteur avant modification, suppression ou clôture.
- Vérification de la validité des réponses.
- Interdiction des participations après la clôture.
- Prévention des participations multiples non autorisées.

### Gestion des accès concurrents

Le système utilise la commande `flock` pour protéger les opérations critiques.

Les verrous permettent notamment de protéger :

- La génération des identifiants.
- La création et la modification des votes.
- L'enregistrement des réponses.
- La suppression des votes.
- L'écriture dans les journaux.

Ce mécanisme limite les risques d'incohérence lorsque plusieurs utilisateurs accèdent simultanément au système.

## 11. Extension : journalisation des activités

L'extension choisie est la journalisation des activités des utilisateurs.

Les opérations journalisées sont enregistrées dans :

```text
data/logs/activity.log
```

Chaque entrée contient :

```text
timestamp|utilisateur|commande|id_vote
```

Exemple :

```text
1797350400|test|newvote|1
1797350460|votant2|repvote|1
1797350520|votant3|repvote|1
```

Ces informations sont exploitées pour produire les statistiques d'activité du système.

## 12. Résultats et rapports PDF

La commande `resultvote` affiche le nombre de participants, le nombre de voix et le pourcentage de participants ayant sélectionné chaque proposition.

Exemple :

```text
Nombre de participants : 3
Nombre total de voix   : 3

Java    [#######             ] 1 voix (33.33%)
Python  [#############       ] 2 voix (66.67%)
C       [                    ] 0 voix (0.00%)
```

Dans un vote à choix multiple, la somme des pourcentages peut dépasser 100 %.

Les commandes `statvote` et `sysvote` permettent de générer des rapports PDF à l'aide de LaTeX.

Les rapports sont enregistrés dans le dossier `rapports/` de l'installation utilisée.

Sur le serveur de démonstration :

```text
/opt/runvote/rapports/
```

## 13. Tests réalisés

Le système a été testé sur un serveur physique Kali Linux avec plusieurs comptes utilisateurs connectés simultanément.

Les tests ont notamment porté sur :

- La création et la consultation des votes.
- La participation simultanée de plusieurs utilisateurs.
- La modification des réponses.
- Le refus des participations en double.
- Le contrôle des droits des utilisateurs.
- La clôture des votes.
- Le refus des réponses après clôture.
- La génération des résultats.
- La génération des rapports PDF.
- La protection des fichiers de données.
- La restriction des accès SSH.

## 14. Limites et perspectives d'amélioration

- Automatisation complète de l'installation du serveur.
- Récupération distante des rapports PDF par les votants.
- Amélioration de la journalisation des opérations refusées.
- Isolation des rapports PDF par utilisateur.
- Ajout de votes privés ou anonymes.
- Mise en place d'une interface graphique.

## 15. Auteurs

Projet réalisé dans le cadre de la Licence 3 Informatique.

Université de Bourgogne — Année universitaire 2026-2027.

Module : Systèmes et Réseaux.
