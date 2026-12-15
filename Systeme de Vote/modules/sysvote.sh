#!/bin/bash

# Générer un rapport statistique global du système
cmd_sysvote() {

    local debut fin periode
    local contenu bilan activites titre nom_fichier

    # Vérification des arguments
    if [ "$#" -ne 0 ] && [ "$#" -ne 2 ]; then
        echo "Usage : sysvote [date_debut date_fin]"
        return 1
    fi

    # Période par défaut
    debut=0
    fin=$(date +%s)
    periode="Toutes les activites enregistrees"

    # Récupération de la période demandée
    if [ "$#" -eq 2 ]; then

        debut=$(date -d "$1" +%s 2>/dev/null) || {
            echo "Date de debut invalide."
            return 1
        }

        fin=$(date -d "$2 23:59:59" +%s 2>/dev/null) || {
            echo "Date de fin invalide."
            return 1
        }

        if [ "$debut" -gt "$fin" ]; then
            echo "Periode invalide."
            return 1
        fi

        periode="$(fmt_date "$debut") - $(fmt_date "$fin")"

    fi

    # Calcul des statistiques globales des votes
    bilan=$(
        (
            flock -s 201 || exit 1

            total=0
            ouverts=0
            clos=0
            termines=0
            participations=0

            for fichier in "$DATA"/votes/*.vote; do

                [ -f "$fichier" ] || continue

                id=$(basename "$fichier" .vote)

                total=$((total + 1))

                statut=$(vote_status "$id") || exit 1

                case "$statut" in

                    ouvert)
                        ouverts=$((ouverts + 1))
                        ;;

                    clos)
                        clos=$((clos + 1))
                        ;;

                    termine)
                        termines=$((termines + 1))
                        ;;

                esac

                nb=$(awk '
                    /^\[REPONSES\]$/ {
                        section=1
                        next
                    }

                    section && NF {
                        compteur++
                    }

                    END {
                        print compteur+0
                    }
                ' "$fichier") || exit 1

                participations=$((participations + nb))

            done

            echo "Nombre total de votes : $total"
            echo "Votes ouverts : $ouverts"
            echo "Votes clos : $clos"
            echo "Votes termines : $termines"
            echo "Nombre de participations : $participations"

        ) 201>>"$DATA/votes.lock"
    ) || return 1

    # Calcul des statistiques d'activité
    activites=$(
        (
            flock -s 202 || exit 1

            awk -v debut="$debut" \
                -v fin="$fin" \
                -v type="global" \
                -f "$AWK_DIR/statistiques.awk" \
                "$DATA/logs/activity.log"

        ) 202>>"$DATA/logs/activity.lock"
    ) || return 1

    # Regroupement des statistiques
    contenu="ETAT ACTUEL DU SYSTEME
------------------------------
$bilan

STATISTIQUES D'ACTIVITE
------------------------------
$activites"

    # Préparation du titre
    titre="Statistiques globales du systeme
Utilisateur : $USER_NAME
Date du rapport : $(date '+%d/%m/%Y %H:%M:%S')
Periode des activites : $periode"

    # Nom du fichier PDF
    if [ "$#" -eq 2 ]; then

        nom_fichier="sysvote_global_$(date -d "@$debut" +%Y-%m-%d)_$(date -d "@$fin" +%Y-%m-%d)"

    else

        nom_fichier="sysvote_global"

    fi

    # Génération du rapport PDF
    generer_pdf "$titre" "$contenu" "$nom_fichier" || return 1

    # Journalisation
    log_action "sysvote" "-" || {
        echo "Erreur de journalisation." >&2
    }

    return 0
}