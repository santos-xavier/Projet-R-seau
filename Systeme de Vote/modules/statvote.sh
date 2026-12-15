#!/bin/bash

# Génère les statistiques d'un vote ou d'un utilisateur
cmd_statvote() {
    local cible type id debut fin
    local date_debut date_fin

    # Vérification du nombre d'arguments
    if [ "$#" -ne 1 ] && [ "$#" -ne 3 ]; then
        echo "Usage : statvote <idvote|user> [date_debut date_fin]"
        return 1
    fi

    cible="$1"
    if ! [[ "$cible" =~ ^[A-Za-z0-9_-]+$ ]]; then
        echo "Cible invalide."
        return 1
    fi

    # Identification de la cible
    if [[ "$cible" =~ ^[0-9]+$ ]]; then
        type="vote"
    else
        type="user"
    fi

    # Période par défaut
    debut=0
    fin=$(date +%s)

    # Si une période est précisée
    if [ "$#" -eq 3 ]; then

        date_debut="$2"
        date_fin="$3"

        debut=$(date -d "$date_debut" +%s 2>/dev/null) || {
            echo "Date de début invalide."
            return 1
        }

        fin=$(date -d "$date_fin 23:59:59" +%s 2>/dev/null) || {
            echo "Date de fin invalide."
            return 1
        }

        if [ "$debut" -gt "$fin" ]; then
            echo "Période invalide."
            return 1
        fi
    fi

    # Calcul des statistiques
    local contenu titre nom_fichier

   contenu=$(
    (
        flock -s 202 || exit 1

        awk -v debut="$debut" \
            -v fin="$fin" \
            -v type="$type" \
            -v cible="$cible" \
            -f "$AWK_DIR/statistiques.awk" \
            "$DATA/logs/activity.log"

    ) 202>>"$DATA/logs/activity.lock"
) || return 1

    # Statistiques de participation et résultats du vote
    if [ "$type" = "vote" ]; then

        local resultats

        resultats=$(
            (
                flock -s 201 || exit 1

                id=$(resolve "$cible") || {
                    echo "Vote introuvable : $cible" >&2
                    exit 1
                }

                echo "INFORMATIONS DU VOTE"
                echo "------------------------------"
                echo "Nom : $(meta_get "$id" nom)"
                echo "Auteur : $(meta_get "$id" auteur)"
                echo "Question : $(meta_get "$id" question)"
                echo "Statut : $(vote_status "$id")"
                echo

                echo "RESULTATS ACTUELS DU VOTE"
                echo "------------------------------"

                awk -f "$AWK_DIR/resultats.awk" \
                    "$DATA/votes/$id.vote"

            ) 201>>"$DATA/votes.lock"
        ) || return 1

        # Regroupement des résultats et des activités
        contenu="$resultats

STATISTIQUES D'ACTIVITE
------------------------------
$contenu"

    fi

    # Préparation du titre
    local periode

    if [ "$debut" -eq 0 ]; then
        periode="Toutes les activites enregistrees"
    else
        periode="$(fmt_date "$debut") - $(fmt_date "$fin")"
    fi

    titre="Statistiques : $type $cible
Utilisateur : $USER_NAME
Date du rapport : $(date '+%d/%m/%Y %H:%M:%S')
Periode des activites : $periode"

    # Nom unique du rapport
    # Nom du rapport selon la cible et la période
if [ "$#" -eq 3 ]; then
    nom_fichier="statvote_${type}_${cible}_$(date -d "@$debut" +%Y-%m-%d)_$(date -d "@$fin" +%Y-%m-%d)"
else
    nom_fichier="statvote_${type}_${cible}"
fi

    # Génération du PDF
    generer_pdf "$titre" "$contenu" "$nom_fichier" || return 1

    # Journalisation
    if [ "$type" = "vote" ]; then
        log_action "statvote" "$cible"
    else
        log_action "statvote" "-"
    fi
}
