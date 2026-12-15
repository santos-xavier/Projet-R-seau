#!/bin/bash

# Affiche les résultats d'un vote
cmd_resultvote() {
    local id fichier statut

    # Vérification des arguments
    if [ "$#" -ne 1 ]; then
        echo "Usage : resultvote <idvote|nom>"
        return 1
    fi

    (
        flock -s 201 || exit 1

        # Recherche du vote
        id=$(resolve "$1") || {
            echo "Vote introuvable : $1"
            exit 1
        }

        fichier="$DATA/votes/$id.vote"
        statut=$(vote_status "$id") || exit 1

        echo "========================================"
        echo "RÉSULTATS DU VOTE #$id"
        echo "========================================"
        echo "Nom      : $(meta_get "$id" nom)"
        echo "Question : $(meta_get "$id" question)"
        echo "Statut   : $statut"
        echo

        if [ "$statut" = "ouvert" ]; then
            echo "Attention : résultats provisoires."
            echo
        fi

        # Exécution du script AWK
        awk -f "$AWK_DIR/resultats.awk" "$fichier" || exit 1

        log_action "resultvote" "$id" || echo "Erreur de journalisation." >&2

    ) 201>>"$DATA/votes.lock"
}