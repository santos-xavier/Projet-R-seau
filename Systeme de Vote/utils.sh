# Génère un identifiant unique en protégeant les accès concurrents
next_id() {
    local id

    (
        flock -x 200 || exit 1

        id=$(cat "$DATA/next_id") || exit 1
        echo $((id + 1)) > "$DATA/next_id" || exit 1
        echo "$id"

    ) 200>>"$DATA/next_id.lock"
}

#----------------------------------------------------------------------

# Récupère la valeur d'une métadonnée d'un vote
# meta_get <id> <clé>
meta_get() {
    awk -v cle="$2" '
        /^\[PROPOSITIONS\]$/ { exit }

        index($0, cle "=") == 1 {
            print substr($0, length(cle) + 2)
            exit
        }
    ' "$DATA/votes/$1.vote"
}

#-------------------------------------------------------------------------

# Recherche un vote par son identifiant ou son nom
# resolve <id|nom> -> affiche l'identifiant
resolve() {
    local arg="$1" id

    id=$(awk -F'|' -v arg="$arg" '
        $1 == arg || $2 == arg {
            print $1
            exit
        }
    ' "$DATA/index") || return 1

    if [ -n "$id" ] && [ -f "$DATA/votes/$id.vote" ]; then
        echo "$id"
        return 0
    fi

    return 1
}

#--------------------------------------------------------------------------

# Convertit un timestamp en date lisible
fmt_date() {
    date -d "@$1" "+%d/%m/%Y %H:%M"
}

#----------------------------------------------------------------------

# Détermine le statut actuel d'un vote
vote_status() {
    local st fin

    st=$(meta_get "$1" statut) || return 1
    fin=$(meta_get "$1" fin) || return 1

    if ! [[ "$fin" =~ ^[0-9]+$ ]]; then
        return 1
    fi

    if [ "$st" = "clos" ]; then
        echo "clos"

    elif [ "$st" != "ouvert" ]; then
        return 1

    elif [ "$(date +%s)" -ge "$fin" ]; then
        echo "termine"

    else
        echo "ouvert"
    fi
}


#---------------------------------------------------------------

# generer_pdf <titre> <contenu> <nom_fichier>
generer_pdf() {
    local titre="$1"
    local contenu="$2"
    local nom_fichier="$3"
    local tmp_dir

    # Vérification de LaTeX
    if ! command -v pdflatex >/dev/null 2>&1; then
        echo "Erreur : pdflatex n'est pas installé."
        return 1
    fi

    # Création d'un dossier temporaire
    tmp_dir=$(mktemp -d) || return 1

    # Enregistrement du titre et des statistiques
    printf '%s\n' "$titre" > "$tmp_dir/titre.txt"
    printf '%s\n' "$contenu" > "$tmp_dir/contenu.txt"

    # Création du document LaTeX
    cat > "$tmp_dir/rapport.tex" <<'EOF'
\documentclass[12pt,a4paper]{article}
\usepackage[utf8]{inputenc}
\usepackage[T1]{fontenc}
\usepackage[margin=2cm]{geometry}
\usepackage{verbatim}

\begin{document}

\begin{center}
    {\Large\textbf{SYSTEME DE VOTE A DISTANCE}}

    \vspace{0.5cm}

    {\large Rapport statistique}
\end{center}

\hrule
\vspace{0.5cm}

\verbatiminput{titre.txt}

\section*{Statistiques}

\verbatiminput{contenu.txt}

\vfill
\hrule

\begin{center}
    Rapport genere automatiquement.
\end{center}

\end{document}
EOF

    # Compilation du document
    if ! (
        cd "$tmp_dir" &&
        pdflatex -interaction=nonstopmode \
                 -halt-on-error rapport.tex > /dev/null
    ); then
        echo "Erreur lors de la génération du PDF."
        rm -rf -- "$tmp_dir"
        return 1
    fi

    # Déplacement du PDF dans le dossier rapports
    if ! mv -- "$tmp_dir/rapport.pdf" "$RAPPORTS/$nom_fichier.pdf"; then
        rm -rf -- "$tmp_dir"
        return 1
    fi

    # Suppression des fichiers temporaires
    rm -rf -- "$tmp_dir"

    echo "Rapport PDF généré :"
    echo "$RAPPORTS/$nom_fichier.pdf"
}