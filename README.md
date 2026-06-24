# Compte rendu Exercice 2 : analyse statique avec Semgrep

## Méthode utilisée

J'ai commencé par cloner le dépôt cible :

```bash
git clone https://github.com/trottomv/python-insecure-app ./target
```

Avant de lancer le scan principal, j'ai effectué une connexion Semgrep afin d'accéder aux règles supplémentaires disponibles avec un compte gratuit. Sans cette connexion, Semgrep fonctionne, mais il affiche un message indiquant que certaines règles Pro ne sont pas utilisées.

```bash
docker compose run --rm semgrep login
```

Après la connexion, j'ai lancé le scan :

```bash
docker compose run --rm semgrep
```

La commande correspondante est :

```bash
semgrep scan   --config=auto   --config=p/security-audit   --config=p/owasp-top-ten
```

## Résultat du scan automatique

Après connexion, Semgrep indique qu'il utilise davantage de règles, dont des règles Pro :

```text
Scanning 24 files (only git-tracked) with 3021 Code rules:

Language      Rules   Files          Origin      Rules
<multilang>      50      24          Pro rules    1879
python         1189       3          Community    1142
yaml             35       2
dockerfile        6       2
bash              4       2
```

Le résumé du scan est le suivant :

```text
Scan completed successfully.
Findings: 0
Rules run: 1281
Targets scanned: 24
Ran 1281 rules on 24 files: 0 findings.
```

Le résultat automatique ne remonte donc aucune vulnérabilité.

## Analyse manuelle du code

En relisant les fichiers principaux de l'application, j'ai identifié deux points sensibles.

Dans `app/config.py`, un token est écrit directement dans le code :

```python
SUPER_SECRET_TOKEN = "5u93R53Cr3tT0k3n"
```

Ce type de pratique est risqué, car toute personne ayant accès au dépôt peut récupérer ce token. De plus, sa rotation devient plus difficile puisqu'il est lié au code source.

Dans `app/main.py`, un template Jinja2 est construit à partir d'une entrée utilisateur :

```python
content = f"<h1>Hello, {name}!</h1>..."
return Template(content).render()
```

Cette construction peut ouvrir la porte à une injection de template côté serveur, aussi appelée SSTI. Dans certains cas, ce type de faille peut aller jusqu'à l'exécution de code sur le serveur.

## Ajout de règles personnalisées

Comme les règles automatiques ne détectaient pas ces deux vulnérabilités, j'ai ajouté des règles Semgrep personnalisées dans un fichier `custom-rules.yml`. J'ai ensuite relancé un scan avec ces règles.

```bash
semgrep scan --config=custom-rules.yml ./target
```

Cette fois, Semgrep détecte bien deux résultats :

```text
Findings: 2
hardcoded-secret-token        app/config.py:15
jinja2-ssti-template-render   app/main.py:41
```

## Réponses aux questions

### Quelles vulnérabilités ont été identifiées ?

Deux vulnérabilités principales ont été identifiées : un secret codé en dur dans le fichier de configuration et une injection de template Jinja2 dans le fichier principal de l'application.

### Quels risques présentent-elles ?

Le secret codé en dur peut être récupéré par une personne ayant accès au dépôt. La faille SSTI est plus critique, car elle peut permettre à un attaquant d'injecter des expressions dans le moteur de template et, selon le contexte, d'exécuter du code côté serveur.

### Les résultats sont-ils tous pertinents ?

Le scan automatique ne remonte aucun finding, alors que l'analyse manuelle montre deux vulnérabilités. Cela met en évidence un faux négatif. Le résultat `0 finding` ne doit donc pas être interprété comme une garantie de sécurité.

### Quelles corrections recommander ?

Le token doit être retiré du code et chargé depuis une variable d'environnement ou un coffre-fort de secrets. Pour la partie Jinja2, il faut éviter de construire un template à partir d'une entrée utilisateur. Il est préférable d'utiliser un template fixe et de passer les variables au moteur de rendu de manière contrôlée.