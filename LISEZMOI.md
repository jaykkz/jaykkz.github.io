# Carnet de Rouille

Ton carnet d'urbex avec les cartes swisstopo. Il s'installe sur ton téléphone et marche hors ligne.

## Mettre l'app en ligne (gratuit, 2 minutes)

L'app a besoin d'une adresse en `https://` pour s'installer et te localiser.

**Le plus simple : Netlify Drop**
1. Va sur https://app.netlify.com/drop
2. Glisse **tout ce dossier** (`carnet-de-rouille-app`) dans la page.
3. Netlify te donne une adresse du type `https://nom-au-hasard.netlify.app`. Crée un compte gratuit pour la garder plus de 24 h.

**Ou GitHub Pages**
1. Crée un dépôt sur GitHub et envoie-y les fichiers de ce dossier.
2. Va dans Settings → Pages → Branch `main` → Save.
3. Ton app est en ligne à `https://ton-pseudo.github.io/nom-du-depot/`.

Ton carnet n'est **pas** stocké sur ce serveur : il ne contient que l'app. Tes spots, tes photos et tes annotations restent dans ton téléphone.

## L'installer sur le téléphone

- **iPhone (Safari)** : ouvre l'adresse → bouton Partager → « Sur l'écran d'accueil ».
- **Android (Chrome)** : ouvre l'adresse → menu ⋮ → « Installer l'application ».

## À savoir

- **Sauvegarde** : tes données vivent seulement dans ton téléphone. Va dans Carnet → Sauvegarde → « Exporter le carnet » de temps en temps. Si tu supprimes l'app ou les données du navigateur, tout part.
- **Hors ligne** : sur la carte, bouton calques → « Garder cette zone hors ligne » avant de partir. Les zones que tu as déjà regardées restent aussi en mémoire.
- **Envoyer un lien** : sans crew, le bouton « Envoyer un lien » d'un spot crée un lien. Ton pote l'ouvre et peut ajouter le spot à ses envies. Envoie-le en privé : le lien contient la position.
- **Appui long sur la carte** : nouveau spot, annotation ou copie des coordonnées à cet endroit.
- **Carte ancienne** : calques → « Carte ancienne », puis choisis l'année (1880 à 2010) pour voir un bâtiment à son époque.
- Les cartes viennent de swisstopo (Office fédéral de topographie). Leur usage est libre, avec la mention « © swisstopo ».

## Le dossier d'un lieu

Touche un marqueur sur la carte (ou un spot dans la liste) : un volet s'ouvre avec tout sur le lieu.

- **Aperçu** : infos, boutons Modifier, Itinéraire, Partager.
- **Risques** : niveau de danger, difficulté d'accès, risques cochés (amiante, planchers, caméras…), notes sur l'entrée et les repères posés autour.
- **Photos** : tes photos de l'explo.
- **Archives** : le lieu sur les cartes swisstopo de 1900, 1950, 1980 et d'aujourd'hui (en touchant une vignette, la carte s'ouvre à cette année-là). Tu peux aussi ajouter tes propres archives : photos d'époque, plans, articles, cartes postales, liens.
- **Histoire** : année de construction et d'abandon, ancien usage, ce qu'on sait du lieu, sources.

## Le crew (carte partagée entre potes)

Le crew a besoin d'un petit serveur gratuit, **Supabase**. Une seule personne le met en place, une seule fois (15 minutes environ) :

1. Crée un compte sur https://supabase.com, puis **New project** (région : Europe, Zurich ou Frankfurt).
2. Dans le projet, ouvre **SQL Editor → New query**, colle tout le fichier `supabase-schema.sql`, puis clique sur **Run**.
3. Va dans **Authentication → Sign In / Providers → Email** et désactive **Confirm email**. Sinon chaque membre devra cliquer sur un lien reçu par e-mail avant de se connecter.
4. Va dans **Project Settings → API** et copie **Project URL** et la clé **anon public** dans `config.js`.
5. Remets le dossier en ligne (Netlify Drop) : tout le crew utilise la même adresse.

Ensuite, dans l'onglet **Crew** de l'app :
- Chacun crée son compte : un **pseudo** (c'est lui que le crew voit), un e-mail et un mot de passe. L'e-mail n'est jamais montré aux autres.
- Une personne crée le crew, puis invite les autres **par leur pseudo**. Les invités acceptent dans leur onglet Crew.
- Pour partager : dans le dossier d'un spot, « Partager au crew ». Pour un repère ou un tracé, coche « Partager avec… » en l'enregistrant. Les photos et archives du spot partent avec, mais pas les noms de tes compagnons d'explo.
- Les éléments du crew apparaissent sur ta carte avec un **cercle doré**, et se mettent à jour en direct. « Ajouter à mon carnet » en garde une copie chez toi.

À savoir :
- Le projet Supabase gratuit se met en pause après une semaine sans aucune activité. Il suffit de le relancer depuis le tableau de bord Supabase.
- Seuls les membres actifs d'un crew peuvent voir ses partages et ses photos. Le fondateur peut retirer un membre ou dissoudre le crew.
- Le reste de ton carnet ne quitte jamais ton téléphone.

## Fichiers

| Fichier | Rôle |
|---|---|
| `index.html` | toute l'app |
| `sw.js` | mode hors ligne (app + tuiles de carte) |
| `manifest.webmanifest` | installation sur le téléphone |
| `config.js` | adresse et clé du serveur du crew |
| `supabase-schema.sql` | base de données et règles d'accès du crew |
| `icon-*.png` | icônes |
