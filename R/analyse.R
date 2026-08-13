# ==============================================================================
# Analyse des discours et des emotions des grandes compagnies d'assurance
#
# Auteur  : Domnic Macdonald
# Contexte: projet de Data Science, Master 2 Strategie Internationale et
#           Intelligence Economique, Universite Paris 1 Pantheon-Sorbonne
#
# Objet   : croiser les indicateurs financiers de 18 grandes compagnies
#           d'assurance mondiales avec l'analyse textuelle de leurs
#           presentations institutionnelles (mots-cles, emotions), afin de
#           situer chaque entreprise dans un espace factoriel commun.
#
# Usage   : Rscript R/analyse.R          (depuis la racine du depot)
#           Les figures sont ecrites dans outputs/.
#
# Note    : ce script reconstitue proprement une analyse menee a l'origine en
#           console. Les choix methodologiques d'origine ont ete conserves
#           pour rester coherents avec le rapport ; leurs limites sont
#           signalees en commentaire et discutees dans le README.
# ==============================================================================

# ------------------------------------------------------------------------------
# 0. Configuration
# ------------------------------------------------------------------------------

packages <- c("rio", "tm", "SnowballC", "wordcloud", "FactoMineR",
              "factoextra", "syuzhet")

manquants <- packages[!sapply(packages, requireNamespace, quietly = TRUE)]
if (length(manquants) > 0) {
  stop("Packages manquants : ", paste(manquants, collapse = ", "),
       "\nInstaller avec : install.packages(c(",
       paste0('"', manquants, '"', collapse = ", "), "))")
}

invisible(lapply(packages, library, character.only = TRUE))

CHEMIN_DONNEES <- file.path("data", "insurance.xlsx")
DOSSIER_SORTIE <- "outputs"
LARGEUR <- 1400; HAUTEUR <- 1000; RESOLUTION <- 150

if (!dir.exists(DOSSIER_SORTIE)) dir.create(DOSSIER_SORTIE, recursive = TRUE)

# Ouvre un fichier PNG, execute le trace, referme proprement meme en cas d'erreur.
figure <- function(nom, expr, largeur = LARGEUR, hauteur = HAUTEUR) {
  chemin <- file.path(DOSSIER_SORTIE, paste0(nom, ".png"))
  png(chemin, width = largeur, height = hauteur, res = RESOLUTION)
  on.exit(dev.off(), add = TRUE)
  force(expr)
  message("  figure ecrite : ", chemin)
}

set.seed(42)  # les nuages de mots sont tires aleatoirement

# ------------------------------------------------------------------------------
# 1. Chargement des donnees
# ------------------------------------------------------------------------------

message("\n[1/7] Chargement des donnees")

if (!file.exists(CHEMIN_DONNEES)) {
  stop("Fichier introuvable : ", CHEMIN_DONNEES,
       "\nLancer le script depuis la racine du depot.")
}

insurance <- rio::import(CHEMIN_DONNEES)

# Variables : Nom, Pays, Secteurassurance, Effectif, CA, Benefice, Actif,
#             Valeurboursiere (indicateurs en milliards USD), Presentation (texte).
insurance$Pays <- factor(insurance$Pays)
insurance$Secteurassurance <- factor(insurance$Secteurassurance)

message("  ", nrow(insurance), " compagnies, ", ncol(insurance), " variables")
str(insurance, give.attr = FALSE)

# ------------------------------------------------------------------------------
# 2. Donnees quantitatives
# ------------------------------------------------------------------------------

message("\n[2/7] Description des indicateurs financiers")

quantitatives <- c("Effectif", "CA", "Benefice", "Actif", "Valeurboursiere")
print(summary(insurance[, quantitatives]))

# Valeurs manquantes : le rapport releve qu'Elevance Health en concentre
# plusieurs, ce qui limite son interpretation.
na_par_ligne <- rowSums(is.na(insurance[, quantitatives]))
if (any(na_par_ligne > 0)) {
  message("  compagnies avec valeurs manquantes :")
  print(data.frame(Nom = insurance$Nom[na_par_ligne > 0],
                   NA_count = na_par_ligne[na_par_ligne > 0]))
}

figure("01_indicateurs_financiers", {
  op <- par(mfrow = c(2, 3), mar = c(4, 4, 3, 1))
  for (v in quantitatives) {
    barplot(setNames(insurance[[v]], substr(insurance$Nom, 1, 12)),
            main = v, las = 2, cex.names = 0.5, col = "steelblue", border = NA)
  }
  par(op)
})

# ------------------------------------------------------------------------------
# 3. Preparation du corpus textuel
# ------------------------------------------------------------------------------

message("\n[3/7] Preparation du corpus")

# Les presentations sont redigees en francais. Le travail d'origine s'appuyait
# sur les outils anglophones de tm, et compensait en retirant a la main une
# poignee de mots outils francais. Le pipeline est ici parametre par la langue,
# ce qui permet de reproduire la version d'origine ET d'en produire une version
# corrigee, comparees en section 4.
MOTS_OUTILS_MANUELS <- c("pour", "nous", "des", "les", "dans", "nos", "aux", "une")

# La liste francaise de tm laisse passer quelques mots outils tres frequents
# dans ce corpus. Ils sont retires explicitement plutot que silencieusement :
# aucun ne porte de sens metier, et leur presence ecrasait les termes utiles.
MOTS_OUTILS_RESIDUELS <- c("plus", "tant", "dont", "tout", "tous", "etre",
                           "être", "bien", "ainsi", "afin", "tels", "chaque",
                           "autres", "toujours", "egalement", "également",
                           "notamment", "seulement", "environ", "ou", "où")

nettoyer <- content_transformer(function(x, motif, remplacement) {
  gsub(motif, remplacement, x)
})

# Racinisation puis recomposition : stemDocument tronque les mots, stemCompletion
# les rend lisibles en les remplacant par la forme complete la plus frequente.
completer <- function(document, dictionnaire) {
  mots <- unlist(strsplit(as.character(document), " "))
  complets <- stemCompletion(mots, dictionary = dictionnaire)
  PlainTextDocument(stripWhitespace(paste(complets, collapse = " ")))
}

preparer_corpus <- function(textes, langue, mots_manuels = character(0)) {
  corpus <- Corpus(VectorSource(textes))
  corpus <- tm_map(corpus, nettoyer, "[[:punct:]]", " ")
  for (mot in mots_manuels) {
    corpus <- tm_map(corpus, nettoyer, paste0("\\b", mot, "\\b"), " ")
  }
  corpus <- tm_map(corpus, content_transformer(tolower))
  corpus <- tm_map(corpus, removeNumbers)
  corpus <- tm_map(corpus, removeWords, stopwords(langue))
  reference <- corpus
  corpus <- tm_map(corpus, stemDocument, language = langue)
  complet <- lapply(corpus, completer, dictionnaire = reference)
  Corpus(VectorSource(sapply(complet, "[[", 1)))
}

# Version d'origine : stopwords anglais, mots outils francais retires a la main.
corpus_origine <- preparer_corpus(insurance$Presentation, "english",
                                  MOTS_OUTILS_MANUELS)

# Version corrigee : stopwords et racinisation francais, langue reelle des textes.
corpus_revise <- preparer_corpus(insurance$Presentation, "french",
                                 MOTS_OUTILS_RESIDUELS)

figure("02_nuage_version_origine", {
  wordcloud(corpus_origine, min.freq = 5, random.order = FALSE,
            colors = brewer.pal(8, "Dark2"))
})

figure("03_nuage_version_revisee", {
  wordcloud(corpus_revise, min.freq = 5, random.order = FALSE,
            colors = brewer.pal(8, "Dark2"))
})

# ------------------------------------------------------------------------------
# 4. Matrice documents-termes et comparaison des deux pipelines
# ------------------------------------------------------------------------------

message("\n[4/7] Matrice documents-termes")

# Ponderation TF-IDF : un terme employe par peu d'entreprises est plus
# discriminant qu'un terme present partout ("assurance" n'apprend rien).
construire_matrice <- function(corpus, noms, parcimonie = 0.4) {
  mdt <- DocumentTermMatrix(corpus, control = list(weighting = weightTfIdf))
  mdt <- removeSparseTerms(mdt, parcimonie)
  m <- as.matrix(mdt)
  rownames(m) <- noms
  m
}

matrice_origine <- construire_matrice(corpus_origine, insurance$Nom)
matrice <- construire_matrice(corpus_revise, insurance$Nom)

message("  version d'origine : ", ncol(matrice_origine), " termes")
message("    ", paste(colnames(matrice_origine), collapse = ", "))
message("  version revisee   : ", ncol(matrice), " termes")
message("    ", paste(colnames(matrice), collapse = ", "))

# Part des termes retenus qui sont des mots outils, indicateur direct de la
# qualite du filtrage.
mots_vides_fr <- stopwords("french")
bruit <- function(m) round(100 * mean(colnames(m) %in% mots_vides_fr), 1)
message("  mots outils parmi les termes retenus : ",
        bruit(matrice_origine), " % (origine) contre ",
        bruit(matrice), " % (revise)")

# La suite des analyses utilise la version revisee, plus interpretable.

# ------------------------------------------------------------------------------
# 5. Analyse factorielle des correspondances
# ------------------------------------------------------------------------------

message("\n[5/7] Analyse factorielle des correspondances")

# Note de terminologie : le rapport parle d'"Analyse des Correspondances
# Multiples". La methode reellement employee, ici comme dans le travail
# d'origine, est l'analyse factorielle des correspondances simple, CA() de
# FactoMineR. L'ACM (MCA) s'applique a des variables qualitatives, ce qui
# n'est pas le cas de cette matrice de frequences.
afc <- CA(matrice, graph = FALSE)

figure("04_afc_entreprises_termes", {
  print(fviz_ca_biplot(afc, repel = TRUE,
                       title = "Entreprises et termes de leurs presentations"))
})

figure("05_afc_entreprises", {
  print(fviz_ca_row(afc, repel = TRUE, col.row = "steelblue",
                    title = "Positionnement des compagnies"))
})

# Variables illustratives : elles ne construisent pas les axes, elles se
# projettent dessus. Le travail d'origine y placait la colonne Presentation,
# ce qui n'a pas de sens (chaque texte est unique, donc une modalite par
# individu). Pays et Secteurassurance sont les variables qualitatives
# pertinentes, conformement a l'intention decrite dans le rapport.
donnees_completes <- data.frame(
  Effectif = insurance$Effectif,
  Pays = insurance$Pays,
  Secteur = insurance$Secteurassurance,
  matrice,
  check.names = FALSE
)
rownames(donnees_completes) <- insurance$Nom

afc_illustratives <- CA(donnees_completes,
                        quanti.sup = 1, quali.sup = 2:3, graph = FALSE)

figure("06_afc_variables_illustratives", {
  print(fviz_ca_biplot(afc_illustratives, repel = TRUE,
                       title = "AFC avec pays, secteur et effectif en illustratif"))
})

print(round(afc$eig, 3))

# ------------------------------------------------------------------------------
# 6. Analyse des emotions
# ------------------------------------------------------------------------------

message("\n[6/7] Analyse des emotions (lexique NRC)")

# Le lexique NRC associe chaque mot a huit emotions et deux polarites.
# Reserve importante : il est interroge ici en anglais alors que les textes
# sont en francais, seuls les termes communs aux deux langues sont donc
# reconnus. Voir la section Limites du README.
emotions <- get_nrc_sentiment(insurance$Presentation, language = "english")
rownames(emotions) <- insurance$Nom

message("  totaux par emotion :")
print(colSums(emotions))

figure("07_emotions_totales", {
  op <- par(mar = c(8, 4, 3, 1))
  barplot(colSums(emotions), las = 2, col = "darkred", border = NA,
          main = "Emotions cumulees sur l'ensemble des presentations")
  par(op)
})

# Normalisation en profil : chaque entreprise est comparee sur la repartition
# de ses emotions, pas sur la longueur de son texte.
emotions_profil <- emotions
huit_emotions <- 1:8
polarites <- 9:10
emotions_profil[, huit_emotions] <-
  emotions_profil[, huit_emotions] / rowSums(emotions_profil[, huit_emotions])
emotions_profil[, polarites] <-
  emotions_profil[, polarites] / rowSums(emotions_profil[, polarites])
emotions_profil[is.na(emotions_profil)] <- 0

figure("08_emotions_par_entreprise", {
  op <- par(mar = c(4, 10, 3, 6))
  barplot(t(as.matrix(emotions_profil[, huit_emotions])),
          horiz = TRUE, las = 1, cex.names = 0.7,
          col = rainbow(8), border = NA,
          legend.text = colnames(emotions_profil)[huit_emotions],
          args.legend = list(x = "right", inset = c(-0.22, 0), cex = 0.7,
                             bty = "n", xpd = TRUE),
          main = "Profil emotionnel par compagnie")
  par(op)
})

# ------------------------------------------------------------------------------
# 7. Emotions et vocabulaire dans un espace commun
# ------------------------------------------------------------------------------

message("\n[7/7] Croisement emotions et vocabulaire")

emotions_et_termes <- cbind(emotions[, 1:9], matrice)
rownames(emotions_et_termes) <- insurance$Nom

afc_croisee <- CA(emotions_et_termes, graph = FALSE)

figure("09_afc_emotions_termes", {
  print(fviz_ca_biplot(afc_croisee, repel = TRUE,
                       title = "Emotions et vocabulaire des presentations"))
})

utils::write.csv(round(emotions_profil, 4),
                 file.path(DOSSIER_SORTIE, "emotions_par_compagnie.csv"),
                 fileEncoding = "UTF-8")

message("\nTermine. Figures et tableaux disponibles dans ", DOSSIER_SORTIE, "/")
