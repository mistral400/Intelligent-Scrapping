import requests 
from bs4 import BeautifulSoup
import sys

from openpyxl import Workbook
from urllib.parse import urljoin
import json

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")


def get_text_if_not_none(e):
    if e:
        return e.text.strip()
    return None



def telecharger_fichier (url_file, path_file, header=None):
    r = requests.get(url_file, headers=header, stream=True, timeout=30)
    r.raise_for_status()
    with open (path_file, "wb") as f:
        for chunk in r.iter_content(chunk_size=8192):
            if chunk:
                f.write(chunk)


def recuperer_le_vrai_lien_telecharger_ensuite (faux_lien_pdf, header=None):
    reponse=requests.get(faux_lien_pdf, headers=header)
    reponse.raise_for_status()
    html=reponse.text
    petite_soup=BeautifulSoup(html, "html5lib")
    data=json.loads(petite_soup.find("script", id="__NEXT_DATA__").string)
    if not data:
        return print ("Erreur1")
    vrai_lien=data.get("props", {}).get("pageProps", {}).get("previewPdfUrl")
    if not vrai_lien:
        return print ("Erreur2")
    return telecharger_fichier (vrai_lien,"Composant.pdf", header=header)
    

print ("Start")

url = "https://www.lcsc.com/fr/product-detail/C1591.html?s_z=n_q_t_capacitor"

HEADER = {"User-Agent" : "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/150.0.0.0 Safari/537.36"}

response = requests.get(url, headers=HEADER)

# print("Code HTTP :", response.status_code)
# print("URL finale :", response.url)
# print("Type de contenu :", response.headers.get("Content-Type"))
# print("Début de la réponse :", response.text[:500])

response.encoding = response.apparent_encoding

if response.status_code == 200:
    html = response.text
    # print (html)
    f = open ("Digikey.html","w",encoding="utf-8")
    f.write(html)
    f.close()
    soup = BeautifulSoup(html, "html5lib")
    

    # titre  = get_text_if_not_none(soup.find("h1", class_ = "text-[20px] font-Bold-600 text-[#1C1F23] leading-[28px] cursor-pointer"))
    # print(titre)    

    # information_composant = soup.find_all("span", class_ = "break-all cursor-pointer text-major2")
    # titre_information_composant = soup.find_all("td", class_ = "font-Bold-600 w-[138px] align-top py-[8px]")

    # for info, titre_info in zip(information_composant , titre_information_composant):
    #     info = info.text.strip()
    #     titre_info = titre_info.text.strip()
    #     print(f"{titre_info}   {info}")


    # valeur_de_colonne = [info.text.strip() for info in information_composant]
    # nom_de_colonne = [titre_info.text.strip() for titre_info in titre_information_composant]

    # classeur = Workbook()
    # feuille = classeur.active


    # feuille.append(nom_de_colonne)
    # feuille.append(valeur_de_colonne)

    # classeur.save ("Composant.xlsx")


    html_lien = soup.find("a" , class_ = "inline-flex text-primary hover:underline")
    if html_lien and html_lien.get("href"):
        lien_pdf = urljoin (url, html_lien.get("href"))
        print (lien_pdf)
        recuperer_le_vrai_lien_telecharger_ensuite(lien_pdf,header=HEADER)


else:
    print ("Erreur:",response.status_code)

print("==Fin==")




# https://fr.moonbooks.org/Articles/Obtenir-une-liste-des-liens-dune-page-HTML-en-python/


# # Ingredients 
# div_ingredient = soup.find ("div", class_= "ingredients") 
# e_ingredients = div_ingredient.find_all("p")
# for e_ingredients in e_ingredients:
#     print ("INGREDIENT", e_ingredients.text)

# # Preparations
# e_preparation_etape =  soup.find_all("td", class_ = "preparation_etape")
# for e_preparation_etape in e_preparation_etape:
#     print (e_preparation_etape.text)


# def extract_product_page_infos (html):
#     info = {}
#     info ["title"] = ""
#     info ["nb_ratings"] = 0
#     info ["price"] = 0.0
#     info ["description"] = ""

#     bs =BeautifulSoup (html, "htlm5lib")
#     info ["title"] = get_text_if_not_none(bs.find("", class_ = ""))
#     info ["nb_ratings"] = 0
#     nb_rating_text = (get_text_if_not_none(bs.find("", class_ = ""))).split()[0]
#     if nb_rating_text.isdigit():
#         info ["nb_ratings"] = int(nb_rating_text)
