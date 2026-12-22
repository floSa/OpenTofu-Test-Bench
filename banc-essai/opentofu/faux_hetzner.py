#!/usr/bin/env python3
"""Imitation minimale de l'API Hetzner Cloud, en mémoire, sur 127.0.0.1 : de quoi laisser le vrai fournisseur aller au bout.

Elle ne crée aucune machine et ne vérifie ni les prix, ni les stocks, ni les droits. Chaque appel est écrit sur la sortie.
Usage : faux_hetzner.py <port>
"""
import json
import re
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlparse

QUAND = "2026-12-24T00:00:00+00:00"
objets = {"ssh_keys": {}, "firewalls": {}, "volumes": {}, "servers": {}}
compteur = [1000]
LIEU = {"id": 3, "name": "hel1", "description": "Helsinki", "country": "FI", "city": "Helsinki", "latitude": 60.1, "longitude": 24.9, "network_zone": "eu-central"}
TYPE = {"id": 114, "name": "cx23", "description": "CX23", "cores": 2, "memory": 4.0, "disk": 40, "deprecated": False, "deprecation": None,
        "prices": [], "storage_type": "local", "cpu_type": "shared", "category": "cost_optimized", "architecture": "x86", "included_traffic": 0, "locations": []}
IMAGE = {"id": 161547269, "type": "system", "status": "available", "name": "ubuntu-24.04", "description": "Ubuntu 24.04", "image_size": None, "disk_size": 5,
         "created": QUAND, "created_from": None, "bound_to": None, "os_flavor": "ubuntu", "os_version": "24.04", "rapid_deploy": True,
         "protection": {"delete": False}, "deprecated": None, "labels": {}, "deleted": None, "architecture": "x86"}


def nouveau():
    compteur[0] += 1
    return compteur[0]


def action(commande):
    return {"id": nouveau(), "command": commande, "status": "success", "progress": 100, "started": QUAND, "finished": QUAND, "resources": [], "error": None}


def creer(genre, d):
    i = nouveau()
    o = {"id": i, "name": d["name"], "labels": d.get("labels") or {}, "created": QUAND}
    if genre == "ssh_keys":
        o |= {"public_key": d["public_key"], "fingerprint": "00:11"}
    if genre == "firewalls":
        o |= {"rules": d.get("rules", []), "applied_to": []}
    if genre == "volumes":
        o |= {"size": d["size"], "server": None, "location": LIEU, "linux_device": f"/dev/disk/by-id/scsi-0HC_Volume_{i}",
              "protection": {"delete": False}, "status": "available", "format": d.get("format")}
    if genre == "servers":
        o |= {"status": "running", "server_type": TYPE, "location": LIEU, "datacenter": {"id": 3, "name": "hel1-dc2", "description": "", "location": LIEU, "server_types": {"supported": [], "available": [], "available_for_migration": []}},
              "image": IMAGE, "iso": None, "rescue_enabled": False, "locked": False, "backup_window": None, "outgoing_traffic": 0, "ingoing_traffic": 0,
              "included_traffic": 0, "protection": {"delete": False, "rebuild": False}, "volumes": [], "load_balancers": [], "primary_disk_size": 40, "placement_group": None, "private_net": [],
              "public_net": {"ipv4": {"id": nouveau(), "ip": "203.0.113.10", "blocked": False, "dns_ptr": ""}, "ipv6": {"id": nouveau(), "ip": "2001:db8::/64", "blocked": False, "dns_ptr": []},
                             "floating_ips": [], "firewalls": [{"id": f["firewall"], "status": "applied"} for f in d.get("firewalls", [])]}}
    objets[genre][i] = o
    return o


class Api(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def rendre(self, code, corps=None):
        print(self.command, self.path, code, flush=True)
        b = json.dumps(corps).encode() if corps is not None else b""
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(b)))
        self.end_headers()
        self.wfile.write(b)

    def traiter(self):
        n = int(self.headers.get("Content-Length") or 0)
        d = json.loads(self.rfile.read(n) or b"{}")
        u = urlparse(self.path)
        q = parse_qs(u.query)
        m = re.fullmatch(r"/v1/(\w+)(?:/(\d+))?(?:/actions/(\w+))?", u.path)
        if not m:
            return self.rendre(404, {"error": {"code": "not_found", "message": "inconnu"}})
        genre, i, acte = m[1], int(m[2] or 0), m[3]
        fixes = {"server_types": TYPE, "images": IMAGE, "locations": LIEU}
        if genre in fixes:
            return self.rendre(200, {genre[:-1]: fixes[genre]} if i else {genre: [fixes[genre]]})
        if genre == "actions":
            un = lambda x: {**action("x"), "id": int(x)}
            return self.rendre(200, {"action": un(i)} if i else {"actions": [un(x) for x in q.get("id", [])]})
        if genre not in objets:
            return self.rendre(404, {"error": {"code": "not_found", "message": genre}})
        bac = objets[genre]
        if self.command == "POST" and not i:
            if any(o["name"] == d["name"] for o in bac.values()):
                return self.rendre(409, {"error": {"code": "uniqueness_error", "message": f"{genre} {d['name']} existe déjà"}})
            o = creer(genre, d)
            return self.rendre(201, {genre[:-1]: o, "action": action("create"), "actions": [], "next_actions": [], "root_password": None})
        if not i:
            return self.rendre(200, {genre: [o for o in bac.values() if o["name"] in q.get("name", [o["name"]])]})
        if i not in bac:
            return self.rendre(404, {"error": {"code": "not_found", "message": "absent"}})
        o = bac[i]
        if acte == "change_protection":
            o["protection"] |= d
        if acte == "attach":
            o["server"] = d["server"]
            objets["servers"][d["server"]]["volumes"].append(i)
        if acte == "detach":
            if o["server"] in objets["servers"]:
                objets["servers"][o["server"]]["volumes"].remove(i)
            o["server"] = None
        if acte:
            return self.rendre(201, {"action": action(acte), "actions": []})
        if self.command == "DELETE":
            if o.get("protection", {}).get("delete"):
                return self.rendre(423, {"error": {"code": "protected", "message": "protégé contre la suppression"}})
            del bac[i]
            for v in objets["volumes"].values():
                if v["server"] == i:
                    v["server"] = None
            return self.rendre(200, {"action": action("delete")}) if genre == "servers" else self.rendre(204)
        return self.rendre(200, {genre[:-1]: o})

    do_GET = do_POST = do_DELETE = do_PUT = traiter


if __name__ == "__main__":
    HTTPServer(("127.0.0.1", int(sys.argv[1])), Api).serve_forever()
