#!/usr/bin/env python3
"""Garde-fou : lit un plan au format JSON (tofu show -json) sur l'entrée standard et refuse ce qui est dangereux.

1. Une ressource Docker dont le nom ne commence pas par « banc-tofu- » (sauf image conservée : keep_locally).
2. La destruction d'une ressource qui porte des données, sauf avec l'option --destruction-acceptee.
Code de sortie : 0 accepté, 1 refusé.
"""
import json
import sys

PREFIXE = "banc-tofu-"
DONNEES = {"docker_volume", "hcloud_volume"}


def controler(plan, destruction_acceptee=False):
    refus = []
    for r in plan.get("resource_changes", []):
        c = r["change"]
        if c["actions"] in (["no-op"], ["read"]):
            continue
        for etat in filter(None, (c.get("before"), c.get("after"))):
            nom = etat.get("name") or ""
            if r["type"] == "docker_image" and etat.get("keep_locally"):
                continue
            if r["type"].startswith("docker_") and not nom.startswith(PREFIXE):
                refus.append(f"{r['address']} : nom « {nom} » hors du préfixe {PREFIXE}")
        if "delete" in c["actions"] and r["type"] in DONNEES and not destruction_acceptee:
            refus.append(f"{r['address']} : destruction de données")
    return refus


if __name__ == "__main__":
    plan = json.load(sys.stdin)
    for r in plan.get("resource_changes", []):
        if r["change"]["actions"] != ["no-op"]:
            print(f"  {'+'.join(r['change']['actions']):15} {r['address']}")
    refus = controler(plan, "--destruction-acceptee" in sys.argv)
    for x in refus:
        print("REFUSÉ  " + x)
    print("plan refusé" if refus else "plan accepté")
    sys.exit(bool(refus))
