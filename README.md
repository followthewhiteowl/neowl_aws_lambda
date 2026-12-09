# NeOwl sur AWS Lambda — kit de départ

*[English version](README.en.md)*

Faire tourner du [NeOwl](https://github.com/followthewhiteowl/neowl) comme
**runtime custom AWS Lambda**. Un handler, un conteneur, zéro dépendance : le
binaire NeOwl est statique et autonome.

## Comment ça marche

Lambda sait exécuter n'importe quel langage via un *runtime custom* : un
exécutable `bootstrap` qui réclame les évènements en HTTP et renvoie les
réponses. Ici, `bootstrap` lance `owl handler.owl`, qui implémente cette boucle.
Ton seul travail : écrire la logique métier.

## Écris ton handler

Tout ton code tient dans `src/app.owl` — une procédure qui reçoit l'évènement
(déjà parsé en JSON) et renvoie la réponse :

```owl
PROCEDURE GereEvenement(event est un JSON) : JSON
	// Une clé JSON absente vaut Null ; "" + ... la ramène à la chaîne vide.
	nom est une chaîne = "" + event.nom
	SI nom = "" ALORS
		nom = "inconnu"
	FIN

	reponse est un JSON
	reponse.message          = "Bonjour " + nom
	reponse.traiteParRuntime = "OWL"
	RENVOYER reponse
FIN
```

Le reste (`handler.owl`, `bootstrap`, `Dockerfile`) est fourni et ne demande
aucune modification.

## Tester en local

Prérequis : Docker. L'image embarque l'émulateur Lambda officiel (RIE), donc
aucun compte AWS n'est requis.

```bash
docker build -t neowl-lambda .

docker run --rm -p 9000:8080 \
  --entrypoint /usr/local/bin/aws-lambda-rie \
  neowl-lambda /var/runtime/bootstrap

# Dans un autre terminal :
curl "http://localhost:9000/2015-03-31/functions/function/invocations" \
  -d '{"nom":"Roger"}'
```

Réponse attendue : `{"message":"Bonjour Roger","traiteParRuntime":"OWL"}`.

> Sous Git Bash (Windows), préfixer `docker`/`curl` par `MSYS_NO_PATHCONV=1`
> pour empêcher la conversion des chemins `/usr/...` et `/var/...`.

## Déployer sur AWS

Une fonction Lambda à base d'image passe par ECR :

```bash
aws ecr create-repository --repository-name neowl-lambda

aws ecr get-login-password --region <région> \
  | docker login --username AWS --password-stdin <compte>.dkr.ecr.<région>.amazonaws.com

docker tag neowl-lambda:latest <compte>.dkr.ecr.<région>.amazonaws.com/neowl-lambda:latest
docker push <compte>.dkr.ecr.<région>.amazonaws.com/neowl-lambda:latest

aws lambda create-function --function-name neowl-lambda \
  --package-type Image \
  --code ImageUri=<compte>.dkr.ecr.<région>.amazonaws.com/neowl-lambda:latest \
  --role arn:aws:iam::<compte>:role/<role-exec-lambda> \
  --architectures x86_64 --timeout 30 --memory-size 512

aws lambda invoke --function-name neowl-lambda \
  --payload '{"nom":"Roger"}' --cli-binary-format raw-in-base64-out reponse.json
```

Architecture **x86_64** (le binaire embarqué est x86_64). Rôle d'exécution : la
politique gérée `AWSLambdaBasicExecutionRole` suffit.

## Fichiers

| Fichier | Rôle |
|---|---|
| `src/app.owl` | Ta logique métier. Le seul fichier à modifier. |
| `src/handler.owl` | La boucle Runtime API. Fourni. |
| `src/bootstrap` | Point d'entrée du conteneur. Fourni. |
| `Dockerfile` | Image Lambda ; tire `owl` de l'image NeOwl officielle (multi-stage). |

## Licence

MIT. Voir [LICENSE](LICENSE).
