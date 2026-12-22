"""API d'exemple : un faux modèle répond, chaque question est gardée dans PostgreSQL."""
import os
import socket

import psycopg
from fastapi import FastAPI

MODELE = os.environ.get("MODELE", "faux-modele-1")
BASE = os.environ["BASE_URL"]
app = FastAPI()


def connexion():
    c = psycopg.connect(BASE, autocommit=True, connect_timeout=3)
    c.execute("CREATE TABLE IF NOT EXISTS questions (id serial PRIMARY KEY, texte text, modele text)")
    return c


@app.get("/sante")
def sante():
    with connexion() as c:
        n = c.execute("SELECT count(*) FROM questions").fetchone()[0]
    return {"etat": "ok", "modele": MODELE, "questions": n, "conteneur": socket.gethostname()}


@app.post("/question")
def question(texte: str):
    with connexion() as c:
        c.execute("INSERT INTO questions (texte, modele) VALUES (%s, %s)", (texte, MODELE))
    return {"modele": MODELE, "reponse": f"Réponse simulée à « {texte} » ({len(texte.split())} mots)"}
