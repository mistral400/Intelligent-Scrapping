import requests 
from bs4 import BeautifulSoup

def get_text_if_not_none(e):
    if e:
        return e.text.strip()
    return None

print ("Start")

url = "https://www.lcsc.com/fr/product-detail/C1591.html?s_z=n_q_t_capacitor"

HEADER = {"User-Agent" : "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/150.0.0.0 Safari/537.36"}

response = requests.get(url, headers = HEADER)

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
    
    # titre = soup.find("h1").text
    # print (titre)

    description = get_text_if_not_none(soup.find("span", class_ = "break-all cursor-pointer text-major2"))
    print(description)

    # # Ingredients 
    # div_ingredient = soup.find ("div", class_= "ingredients") 
    # e_ingredients = div_ingredient.find_all("p")
    # for e_ingredients in e_ingredients:
    #     print ("INGREDIENT", e_ingredients.text)

    # # Preparations
    # e_preparation_etape =  soup.find_all("td", class_ = "preparation_etape")
    # for e_preparation_etape in e_preparation_etape:
    #     print (e_preparation_etape.text)

else:
    print ("Erreur:",response.status_code)

print("==Fin==")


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