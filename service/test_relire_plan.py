"""Vérifie le garde-fou relire_plan.py sur des plans fabriqués."""
from relire_plan import controler


def plan(type_, actions, nom, **champs):
    v = {"name": nom, **champs}
    c = {"actions": actions, "before": v if "delete" in actions else None, "after": v if "create" in actions else None}
    return {"resource_changes": [{"address": f"{type_}.x", "type": type_, "change": c}]}


assert controler(plan("docker_container", ["create"], "banc-tofu-api")) == []
assert controler(plan("docker_container", ["delete"], "rag-open-webui"))
assert controler(plan("docker_container", ["create"], "autre"))
assert controler(plan("docker_image", ["delete"], "postgres:17"))
assert controler(plan("docker_image", ["delete"], "postgres:17", keep_locally=True)) == []
assert controler(plan("docker_volume", ["delete"], "banc-tofu-donnees"))
assert controler(plan("docker_volume", ["delete", "create"], "banc-tofu-donnees"))
assert controler(plan("docker_volume", ["delete"], "banc-tofu-donnees"), destruction_acceptee=True) == []
assert controler(plan("hcloud_volume", ["delete"], "service-ia-donnees"))
print("garde-fou : 9 cas vérifiés")
