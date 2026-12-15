#!/bin/bash

# Permet de participer à un vote ou de modifier sa réponse
cmd_repvote() {
    local modifier=0
    local id statut multi choix reponse fichier tmp
    local -a choix_valides=()

    # Vérification de l'option -m
    if [ "$1" = "-m" ]; then
        modifier=1
        shift
    fi

    # Vérification du nombre d'arguments
    if [ "$#" -lt 2 ]; then
        echo "Usage : repvote [-m] <idvote|nom> <reponse> ..."
        return 1
    fi

    (
        flock -x 201 || exit 1

        # Recherche du vote
        id=$(resolve "$1") || {
            echo "Vote introuvable : $1"
            exit 1
        }

        shift

        fichier="$DATA/votes/$id.vote"

        # Vérification du statut
        statut=$(vote_status "$id") || exit 1

        if [ "$statut" != "ouvert" ]; then
            echo "Ce vote n'est plus ouvert."
            exit 1
        fi

        # Vérification du type de vote
        multi=$(meta_get "$id" multi)

        if [ "$multi" = "0" ] && [ "$#" -ne 1 ]; then
            echo "Ce vote accepte une seule réponse."
            exit 1
        fi

        # Vérification des propositions sélectionnées
        for choix in "$@"; do

            if ! [[ "$choix" =~ ^[1-9][0-9]*$ ]]; then
                echo "Réponse invalide : $choix"
                exit 1
            fi

            if ! awk -F'|' -v c="$choix" '
                /^\[PROPOSITIONS\]$/ { p=1; next }
                /^\[REPONSES\]$/ { exit }
                p && $1 == c { trouve=1 }
                END { exit !trouve }
            ' "$fichier"; then
                echo "Proposition inexistante : $choix"
                exit 1
            fi

            # Empêcher les réponses en double
            for v in "${choix_valides[@]}"; do
                if [ "$v" = "$choix" ]; then
                    echo "Proposition sélectionnée plusieurs fois."
                    exit 1
                fi
            done

            choix_valides+=("$choix")

        done

        # Regroupement des réponses
        reponse=$(IFS=,; echo "${choix_valides[*]}")

        # Vérification d'une réponse existante
        if awk -F'|' -v u="$USER_NAME" '
            /^\[REPONSES\]$/ { r=1; next }
            r && $1 == u { trouve=1 }
            END { exit !trouve }
        ' "$fichier"; then

            if [ "$modifier" -eq 0 ]; then
                echo "Vous avez déjà voté."
                echo "Utilisez -m pour modifier votre réponse."
                exit 1
            fi

            # Modification de la réponse existante
            tmp=$(mktemp "$fichier.XXXXXX") || exit 1

            if awk -F'|' -v u="$USER_NAME" -v rep="$reponse" '
                /^\[REPONSES\]$/ {
                    r=1
                    print
                    next
                }

                r && $1 == u {
                    print u "|" rep
                    next
                }

                { print }
            ' "$fichier" > "$tmp" &&
               mv -- "$tmp" "$fichier"; then

                log_action "repvote-m" "$id" || echo "Erreur de journalisation." >&2
                echo "Réponse modifiée avec succès."
            else
                rm -f -- "$tmp"
                echo "Erreur de modification."
                exit 1
            fi

        else

            if [ "$modifier" -eq 1 ]; then
                echo "Vous n'avez pas encore voté."
                exit 1
            fi

            # Enregistrement de la nouvelle réponse
            printf '%s|%s\n' "$USER_NAME" "$reponse" \
                >> "$fichier" || exit 1

            log_action "repvote" "$id" || echo "Erreur de journalisation." >&2
            echo "Vote enregistré avec succès."

        fi

    ) 201>>"$DATA/votes.lock"
}