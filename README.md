# Analyse des discours et des émotions des grandes compagnies d'assurance

Étude du positionnement de 18 grandes compagnies d'assurance mondiales, en croisant leurs indicateurs financiers avec l'analyse textuelle de leurs présentations institutionnelles : mots-clés, émotions, et projection dans un espace factoriel commun.

Projet de Data Science réalisé en R dans le cadre du Master 2 Stratégie Internationale et Intelligence Économique, Université Paris 1 Panthéon-Sorbonne.

![Vocabulaire des présentations institutionnelles](outputs/03_nuage_version_revisee.png)

---

## La question

Les compagnies d'assurance vendent une promesse immatérielle : la protection contre un risque qui n'est pas encore survenu. Leur discours institutionnel n'est donc pas un accessoire de leur activité, il en est une composante directe.

D'où la question de départ : **peut-on caractériser une compagnie d'assurance par la façon dont elle parle d'elle-même, et ce positionnement discursif recoupe-t-il sa réalité économique ?**

Concrètement, trois sous-questions :

- Quel vocabulaire distingue ces entreprises les unes des autres, au-delà des termes que tout le secteur emploie ?
- Quelles émotions leurs présentations mobilisent-elles ?
- Ces dimensions discursives se rapprochent-elles de leur taille, de leur pays ou de leur segment de marché ?

## Les données

18 compagnies parmi les plus importantes au monde : UnitedHealth Group, Ping An, Allianz, AXA, China Life, Cigna, Elevance Health, Zurich, Chubb, Munich Re, Generali, AIG, MetLife, Tokio Marine, ING, Humana, Travelers, Sun Life.

| Variable | Type | Description |
|---|---|---|
| `Nom`, `Pays`, `Secteurassurance` | Qualitatives | Identité, implantation, segment (vie, non-vie, maladie) |
| `Effectif` | Quantitative | Nombre de collaborateurs |
| `CA`, `Benefice`, `Actif`, `Valeurboursiere` | Quantitatives | Indicateurs financiers, en milliards USD |
| `Presentation` | Texte | Présentation institutionnelle de l'entreprise, en français |

**Provenance et limite de traçabilité.** Les données ont été collectées manuellement en 2023 à partir de sources publiques : présentations institutionnelles publiées par les entreprises et données financières publiques. Le détail des sources n'a pas été conservé au moment de la collecte, ce qui interdit d'en revendiquer la traçabilité. C'est une limite réelle du jeu de données, signalée ici plutôt que passée sous silence. Les textes de présentation restent la propriété de leurs émetteurs et sont reproduits à des fins d'analyse académique.

## La méthode

**Analyse textuelle.** Construction d'un corpus, nettoyage (ponctuation, casse, chiffres, mots vides), racinisation puis recomposition des formes complètes, pondération TF-IDF pour ne conserver que les termes discriminants. Un mot présent chez les 18 entreprises n'apprend rien : « assurance » ne distingue personne.

**Analyse factorielle des correspondances.** Projection de la matrice entreprises × termes dans un espace de dimensions réduites, avec le pays, le segment et l'effectif en variables illustratives, c'est-à-dire projetées sans participer à la construction des axes.

**Analyse des émotions.** Lexique NRC, qui associe chaque mot à huit émotions (colère, anticipation, dégoût, peur, joie, tristesse, surprise, confiance) et deux polarités.

## Les résultats

**Le discours du secteur est massivement positif et fondé sur la confiance.** Sur l'ensemble du corpus, la confiance domine largement les émotions identifiées (55 occurrences), suivie de l'anticipation (15) et de la colère (11). La polarité positive l'emporte nettement sur la négative (84 contre 17). C'est cohérent avec un secteur qui vend de la sécurité : le registre est celui de la solidité et de la projection dans l'avenir.

**Les axes factoriels séparent surtout santé et assurance généraliste.** Les deux premières dimensions concentrent 66 % de la variance. Les assureurs santé américains se distinguent par un vocabulaire de soins et de services, quand les groupes généralistes européens et asiatiques se répartissent sur un axe gestion des risques et présence mondiale.

**Certaines entreprises se démarquent.** UnitedHealth et Allianz combinent un discours de confiance élevé et des indicateurs financiers solides. AIG montre un niveau de confiance faible malgré de bons résultats. MetLife présente une polarité négative marquée alors que sa position financière est stable. Elevance Health reste difficile à situer, plusieurs de ses variables étant manquantes.

L'analyse détaillée figure dans le [rapport complet](rapport/rapport-analyse-discours-assurance.pdf).

## Révision méthodologique : l'effet du prétraitement linguistique

**Les présentations sont rédigées en français, alors que le traitement d'origine s'appuyait sur les listes de mots vides et la racinisation anglaises**, compensées par le retrait manuel de huit mots français. En reprenant le projet pour le publier, j'ai voulu mesurer ce que ce choix coûtait réellement aux résultats.

Le script produit donc les deux versions :

| | Termes retenus | Dont mots vides | Variance sur 2 axes |
|---|---|---|---|
| Traitement d'origine (anglais) | 18 | **44 %** | 43 % |
| Traitement corrigé (français) | 7 | **0 %** | **66 %** |

Le vocabulaire structurant passe de « est, que, sur, ses, qui, avec » à « assurance, entreprise, services, vie, monde ». Près de la moitié des termes qui portaient l'analyse d'origine étaient du bruit grammatical, et la qualité de représentation des deux premiers axes progresse de 23 points.

Le prétraitement n'est donc pas une étape de confort : il décide de ce que l'analyse est capable de voir. Les résultats présentés dans le rapport restent ceux de la méthode d'origine, cette section en documente l'écart.

## Limites

- **Échantillon de 18 individus.** C'est peu pour une analyse factorielle. Les positions relatives sont indicatives, pas des mesures robustes.
- **Le lexique NRC est interrogé en anglais** sur des textes français, donc seuls les termes communs aux deux langues sont reconnus. Les volumes d'émotions sont sous-estimés et il faut les lire en tendance, pas en valeur absolue. Un lexique français serait la correction à apporter.
- **Le rapport emploie l'expression « Analyse des Correspondances Multiples ».** La méthode réellement appliquée, ici comme dans le travail d'origine, est l'analyse factorielle des correspondances simple (`CA()` de FactoMineR). L'ACM s'applique à des variables qualitatives, ce qui n'est pas le cas d'une matrice de fréquences.
- **Les présentations institutionnelles sont du discours produit par l'entreprise sur elle-même.** Elles renseignent sur ce qu'elle veut projeter, pas sur ce qu'elle est.
- **Traçabilité des sources non conservée**, voir plus haut.

## Reproduire l'analyse

Prérequis : R 4.x et les packages `rio`, `tm`, `SnowballC`, `wordcloud`, `FactoMineR`, `factoextra`, `syuzhet`.

```r
install.packages(c("rio", "tm", "SnowballC", "wordcloud",
                   "FactoMineR", "factoextra", "syuzhet"))
```

Puis, depuis la racine du dépôt :

```bash
Rscript R/analyse.R
```

Le script vérifie ses dépendances au démarrage, s'exécute sans interaction et écrit ses neuf figures et son tableau de résultats dans `outputs/`. Il a été exécuté sous R 4.4.1.

## Structure du dépôt

```
├── R/
│   └── analyse.R          # script unique, commenté, reproductible
├── data/
│   └── insurance.xlsx     # 18 compagnies, 9 variables
├── outputs/               # figures et tableau générés par le script
├── rapport/
│   └── rapport-analyse-discours-assurance.pdf
└── LICENSE
```

## Auteur

Domnic Macdonald, Master 2 Stratégie Internationale et Intelligence Économique, Université Paris 1 Panthéon-Sorbonne.

[LinkedIn](https://www.linkedin.com/in/domnic-macdonald/)

## Licence

Le code est publié sous licence MIT, voir [LICENSE](LICENSE).

Le rapport est diffusé pour consultation, dans le cadre d'un travail académique. Les textes de présentation contenus dans le jeu de données sont des communications publiques appartenant aux entreprises citées, reproduites à des fins d'analyse.
