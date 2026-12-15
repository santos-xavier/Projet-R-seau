#!/bin/bash

# Permet de consulter les informations d'un vote
cmd_catvote() {
    local id statut

    if [ -z "$1" ]; then
        echo "Usage : catvote <idvote | nom>"
        return 1
    fi

    (
        flock -s 201 || exit 1

        # Recherche du vote
        id=$(resolve "$1") || {
            echo "Vote introuvable : $1"
            exit 1
        }

        statut=$(vote_status "$id") || {
            echo "Statut du vote invalide."
            exit 1
        }

        # Affichage des métadonnées
        echo "========================================"
        echo "Vote #$id : $(meta_get "$id" nom)"
        echo "========================================"
        echo "Auteur   : $(meta_get "$id" auteur)"
        echo "Créé le  : $(fmt_date "$(meta_get "$id" creation)")"
        echo "Fin le   : $(fmt_date "$(meta_get "$id" fin)")"
        echo "Statut   : $statut"

        if [ "$(meta_get "$id" multi)" = "1" ]; then
            echo "Type     : choix multiple"
        else
            echo "Type     : choix unique"
        fi

        echo
        echo "Question : $(meta_get "$id" question)"
        echo
        echo "Propositions :"

        # Affichage des propositions avec AWK
        awk '
            /^\[PROPOSITIONS\]$/ {
                afficher = 1
                next
            }

            /^\[REPONSES\]$/ {
                exit
            }

            afficher && /^[0-9]+\|/ {
                sub(/\|/, ") ")
                print "  " $0
            }
        ' "$DATA/votes/$id.vote"

    ) 201>>"$DATA/votes.lock"
    log_action "catvote" "$id" || echo "Erreur de journalisation." >&2
}