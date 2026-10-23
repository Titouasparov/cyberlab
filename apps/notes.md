Un site web en anglais qui est le site de airocorp. 

Features:

- créer un compte 
- se connecter pour postuler 

Utilisateur authentifié:
- Suivi de candidature chez airocorp (agence aéronautique). 
- Postuler

Non authentifié:
- Le site non authentifié montre une page présentant l'entreprise airocorp avec des offres d'emploi et le moyen de postuler.
- about us. 

Base de donnée:

- User
    - id
    - email
    - name
    - profil_picture
    - password

- jobOffer
    - id
    - title
    - description

- application (unique jobOfferId,userId)
    - jobOfferId 
    - userId
    - applicationDetails

- applicationDetails
    - state
    - resume_path
    - motivation_letter

Je veux le site en anglais avec laravel suivant DDD