# Image de fonction AWS Lambda à runtime custom NeOwl.

# Version du runtime NeOwl à embarquer (image officielle publique).
# Par défaut 'latest' pour rester à jour ; pour une build reproductible,
# pinner explicitement : docker build --build-arg NEOWL_VERSION=1.11.0 .
ARG NEOWL_VERSION=latest

# Étape 1 — récupérer le binaire owl (statique, autonome) depuis l'image NeOwl.
FROM ghcr.io/followthewhiteowl/neowl:${NEOWL_VERSION}-alpine AS neowl

# Étape 2 — base "OS-only" d'AWS (inclut l'émulateur Lambda pour le test local).
FROM public.ecr.aws/lambda/provided:al2023

# Le runtime : un seul binaire statique, aucune DLL.
COPY --from=neowl /usr/local/bin/owl /var/runtime/owl

# Le code : la boucle Runtime API + la logique métier.
COPY src/app.owl src/handler.owl /var/task/

# Le point d'entrée du runtime custom.
COPY src/bootstrap /var/runtime/bootstrap
RUN chmod 755 /var/runtime/owl /var/runtime/bootstrap

ENTRYPOINT ["/var/runtime/bootstrap"]
