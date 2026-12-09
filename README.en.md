# NeOwl on AWS Lambda — starter kit

*[Version française](README.md)*

Run [NeOwl](https://github.com/followthewhiteowl/neowl) as an **AWS Lambda
custom runtime**. One handler, one container, zero dependencies: the NeOwl
binary is static and self-contained.

## How it works

Lambda can run any language through a *custom runtime*: a `bootstrap`
executable that pulls events over HTTP and posts the responses back. Here,
`bootstrap` launches `owl handler.owl`, which implements that loop. Your only
job is to write the business logic.

## Write your handler

All of your code lives in `src/app.owl` — a procedure that receives the event
(already parsed as JSON) and returns the response:

```owl
PROCEDURE GereEvenement(event est un JSON) : JSON
	// A missing JSON key is Null; "" + ... coerces it to an empty string.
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

Everything else (`handler.owl`, `bootstrap`, `Dockerfile`) is provided and needs
no changes.

## Test locally

Requires Docker. The image bundles the official Lambda emulator (RIE), so no AWS
account is required.

```bash
docker build -t neowl-lambda .

docker run --rm -p 9000:8080 \
  --entrypoint /usr/local/bin/aws-lambda-rie \
  neowl-lambda /var/runtime/bootstrap

# In another terminal:
curl "http://localhost:9000/2015-03-31/functions/function/invocations" \
  -d '{"nom":"Roger"}'
```

Expected response: `{"message":"Bonjour Roger","traiteParRuntime":"OWL"}`.

> On Git Bash (Windows), prefix `docker`/`curl` with `MSYS_NO_PATHCONV=1` to
> stop it from rewriting the `/usr/...` and `/var/...` paths.

## Deploy to AWS

An image-based Lambda function goes through ECR:

```bash
aws ecr create-repository --repository-name neowl-lambda

aws ecr get-login-password --region <region> \
  | docker login --username AWS --password-stdin <account>.dkr.ecr.<region>.amazonaws.com

docker tag neowl-lambda:latest <account>.dkr.ecr.<region>.amazonaws.com/neowl-lambda:latest
docker push <account>.dkr.ecr.<region>.amazonaws.com/neowl-lambda:latest

aws lambda create-function --function-name neowl-lambda \
  --package-type Image \
  --code ImageUri=<account>.dkr.ecr.<region>.amazonaws.com/neowl-lambda:latest \
  --role arn:aws:iam::<account>:role/<lambda-exec-role> \
  --architectures x86_64 --timeout 30 --memory-size 512

aws lambda invoke --function-name neowl-lambda \
  --payload '{"nom":"Roger"}' --cli-binary-format raw-in-base64-out reponse.json
```

Architecture **x86_64** (the bundled binary is x86_64). Execution role: the
managed `AWSLambdaBasicExecutionRole` policy is enough.

## Files

| File | Role |
|---|---|
| `src/app.owl` | Your business logic. The only file to edit. |
| `src/handler.owl` | The Runtime API loop. Provided. |
| `src/bootstrap` | Container entry point. Provided. |
| `Dockerfile` | Lambda image; pulls `owl` from the official NeOwl image (multi-stage). |

## License

MIT. See [LICENSE](LICENSE).
