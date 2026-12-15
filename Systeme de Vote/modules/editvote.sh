#!/bin/bash

# Permet à l'auteur de modifier un vote sans réponse
cmd_editvote() {
    local id auteur statut fichier tmp nom question
    local multi_rep multi fin_str fin_ts opt i autre_id
    local ancien_nom creation
    local -a opts=()

    if [ "$#" -ne 1 ]; then
        echo "Usage : editvote <idvote|nom>"
        return 1
    fi

    id=$(resolve "$1") || {
        echo "Vote introuvable : $1"
        return 1
    }

    fichier="$DATA/votes/$id.vote"

    # Vérification de l'auteur
    auteur=$(meta_get "$id" auteur)

    if [ "$auteur" != "$USER_NAME" ]; then
        echo "Seul l'auteur peut modifier ce vote."
        return 1
    fi

    # Vérification du statut
    statut=$(vote_status "$id") || return 1

    if [ "$statut" != "ouvert" ]; then
        echo "Ce vote n'est plus ouvert."
        return 1
    fi

    # Vérification de l'absence de réponses
    if awk '
        /^\[REPONSES\]$/ { r=1; next }
        r && NF { trouve=1 }
        END { exit !trouve }
    ' "$fichier"; then
        echo "Impossible : ce vote a déjà reçu des réponses."
        return 1
    fi

    ancien_nom=$(meta_get "$id" nom)

    # Saisie du nouveau nom
    read -r -p "Nouveau nom ($ancien_nom) : " nom || return 1

    nom="${nom:-$ancien_nom}"

    if ! [[ "$nom" =~ ^[A-Za-z0-9_-]+$ ]] ||
       [[ "$nom" =~ ^[0-9]+$ ]]; then
        echo "Nom invalide."
        return 1
    fi

    # Saisie de la nouvelle question
    read -r -p "Nouvelle question : " question || return 1

    if [ -z "$question" ]; then
        echo "Question vide."
        return 1
    fi

    # Type de vote
    read -r -p "Choix multiple ? (o/N) : " multi_rep || return 1

    [[ "$multi_rep" =~ ^[oOyY]$ ]] && multi=1 || multi=0

    # Nouvelle date de fin
    read -r -p "Nouvelle date de fin (AAAA-MM-JJ HH:MM) : " fin_str || return 1

    fin_ts=$(date -d "$fin_str" +%s 2>/dev/null) || {
        echo "Date invalide."
        return 1
    }

    if [ "$fin_ts" -le "$(date +%s)" ]; then
        echo "La date doit être dans le futur."
        return 1
    fi

    # Nouvelles propositions
    echo "Nouvelles propositions :"

    while true; do
        read -r -p "Proposition $((${#opts[@]} + 1)) : " opt || return 1

        if [ -z "$opt" ]; then
            if [ "${#opts[@]}" -ge 2 ]; then
                break
            fi

            echo "Il faut au moins deux propositions."
            continue
        fi

        opts+=("$opt")
    done

    # Modification sécurisée
    (
        flock -x 201 || exit 1

        # Vérifier que le vote existe toujours
        [ -f "$fichier" ] || exit 1

        # Vérifier à nouveau l'auteur
        [ "$(meta_get "$id" auteur)" = "$USER_NAME" ] || exit 1

        # Vérifier à nouveau le statut
        [ "$(vote_status "$id")" = "ouvert" ] || {
            echo "Ce vote n'est plus ouvert."
            exit 1
        }

        # Vérifier à nouveau les réponses
        if awk '
            /^\[REPONSES\]$/ { r=1; next }
            r && NF { trouve=1 }
            END { exit !trouve }
        ' "$fichier"; then
            echo "Ce vote a reçu des réponses."
            exit 1
        fi

        # Vérifier la disponibilité du nom
        autre_id=$(resolve "$nom")

        if [ -n "$autre_id" ] && [ "$autre_id" != "$id" ]; then
            echo "Ce nom existe déjà."
            exit 1
        fi

        if [ "$fin_ts" -le "$(date +%s)" ]; then
            echo "La date de fin est dépassée."
            exit 1
        fi

        creation=$(meta_get "$id" creation)

        tmp=$(mktemp "$fichier.XXXXXX") || exit 1

        # Reconstruction du fichier
        {
            echo "id=$id"
            echo "nom=$nom"
            echo "auteur=$auteur"
            echo "question=$question"
            echo "multi=$multi"
            echo "creation=$creation"
            echo "fin=$fin_ts"
            echo "statut=ouvert"

            echo
            echo "[PROPOSITIONS]"

            for ((i=0; i<${#opts[@]}; i++)); do
                printf '%d|%s\n' "$((i + 1))" "${opts[$i]}"
            done

            echo
            echo "[REPONSES]"

        } > "$tmp" || {
            rm -f -- "$tmp"
            exit 1
        }

        # Préparation du nouvel index
        local tmp_index

        tmp_index=$(mktemp "$DATA/index.XXXXXX") || {
            rm -f -- "$tmp"
            exit 1
        }

        if ! awk -F'|' -v id="$id" -v nom="$nom" '
            $1 == id {
                print id "|" nom
                next
            }

            { print }
        ' "$DATA/index" > "$tmp_index"; then
            rm -f -- "$tmp" "$tmp_index"
            exit 1
        fi

        # Remplacement des fichiers
        mv -- "$tmp" "$fichier" || {
            rm -f -- "$tmp" "$tmp_index"
            exit 1
        }

        mv -- "$tmp_index" "$DATA/index" || {
            echo "Erreur de mise à jour de l'index."
            rm -f -- "$tmp_index"
            exit 1
        }
        
        log_action "editvote" "$id" || echo "Erreur de journalisation." >&2
        echo "Vote $id modifié avec succès."

    ) 201>>"$DATA/votes.lock"
}