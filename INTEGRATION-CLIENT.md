# Intégration site client Royal Saveurs

À faire seulement après création du projet Supabase, exécution du SQL et test admin. Le site client actuel envoie la demande par SMS ; garder ce secours.

## Config commune
Même `SUPABASE_URL` et même clé publishable que l'admin. Jamais de clé secrète/service_role.

## Lire produits, prix et disponibilité
```js
async function loadPublicProducts(){
  const r=await fetch(CONFIG.SUPABASE_URL+"/rest/v1/rpc/produits_publics",{
    method:"POST",
    headers:{apikey:CONFIG.SUPABASE_PUBLISHABLE_KEY,Authorization:"Bearer "+CONFIG.SUPABASE_PUBLISHABLE_KEY,"Content-Type":"application/json"},
    body:"{}"
  });
  if(!r.ok) throw new Error("Produits indisponibles");
  return r.json(); // id, nom, categorie, prix, description, disponible
}
```
Rafraîchir à l'ouverture puis toutes les 45 secondes. Si échec : garder l'affichage actuel et le bouton téléphone/SMS.

## Créer une commande
Articles envoyés avec l'`id` produit, le nom affiché et la quantité. Le total est recalculé côté serveur ; si un prix est encore vide, le total retourné est `null` et l'équipe confirme le prix.
```js
async function createOrder({name,phone,mode,time,remark,items}){
  const r=await fetch(CONFIG.SUPABASE_URL+"/rest/v1/rpc/creer_commande",{
    method:"POST",
    headers:{apikey:CONFIG.SUPABASE_PUBLISHABLE_KEY,Authorization:"Bearer "+CONFIG.SUPABASE_PUBLISHABLE_KEY,"Content-Type":"application/json"},
    body:JSON.stringify({
      p_client_nom:name,
      p_client_tel:phone,
      p_retrait:mode+" · "+time,
      p_note:remark||"",
      p_articles:items // [{id,nom,qte}]
    })
  });
  if(!r.ok) throw new Error("Envoi impossible");
  const [order]=await r.json();
  return order; // numero RS-x, code_suivi, total, statut
}
```
Afficher au client le numéro, le code de suivi et « paiement au comptoir / prix confirmé par l'équipe » tant que les prix ne sont pas tous renseignés.

## Suivi client
```js
async function trackOrder(code){
  const r=await fetch(CONFIG.SUPABASE_URL+"/rest/v1/rpc/suivi_commande",{
    method:"POST",
    headers:{apikey:CONFIG.SUPABASE_PUBLISHABLE_KEY,Authorization:"Bearer "+CONFIG.SUPABASE_PUBLISHABLE_KEY,"Content-Type":"application/json"},
    body:JSON.stringify({p_code:code})
  });
  if(!r.ok) throw new Error("Suivi indisponible");
  return (await r.json())[0]||null;
}
```

## Points à valider avec le gérant avant branchement
- Carte complète et prix exacts.
- SMS, WhatsApp ou commande Supabase comme canal principal.
- Délai de préparation, minimum de commande, livraison ou retrait seulement.
- Paiement accepté et mention halal/allergènes.
