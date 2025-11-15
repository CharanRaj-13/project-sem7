# import requests
# from fastapi import APIRouter

# router = APIRouter()

# @router.post("/http_request")
# def http_request(url: str, method: str = "GET", headers: dict = None, body: dict = None):
#     try:
#         # Ensure URL has scheme
#         if not url.startswith("http://") and not url.startswith("https://"):
#             url = "http://" + url

#         # Choose method
#         if method.upper() == "GET":
#             response = requests.get(url, headers=headers)
#         elif method.upper() == "POST":
#             response = requests.post(url, headers=headers, json=body)
#         elif method.upper() == "PUT":
#             response = requests.put(url, headers=headers, json=body)
#         elif method.upper() == "DELETE":
#             response = requests.delete(url, headers=headers)
#         else:
#             return {"error": f"Unsupported HTTP method: {method}"}

#         return {
#             "status_code": response.status_code,
#             "headers": dict(response.headers),
#             "body": response.text[:500]  # limit to 500 chars
#         }
#     except Exception as e:
#         return {"error": str(e)}



import requests
from fastapi import APIRouter
from pydantic import BaseModel
from typing import Optional, Dict, Any

router = APIRouter()

# Define request body structure
class HttpRequestModel(BaseModel):
    url: str
    method: str = "GET"
    headers: Optional[Dict[str, str]] = None
    body: Optional[Dict[str, Any]] = None

@router.post("/http_request")
def http_request(request: HttpRequestModel):
    try:
        url = request.url
        method = request.method.upper()
        headers = request.headers
        body = request.body

        # Ensure URL has scheme
        if not url.startswith("http://") and not url.startswith("https://"):
            url = "http://" + url

        # Choose method
        if method == "GET":
            response = requests.get(url, headers=headers)
        elif method == "POST":
            response = requests.post(url, headers=headers, json=body)
        elif method == "PUT":
            response = requests.put(url, headers=headers, json=body)
        elif method == "DELETE":
            response = requests.delete(url, headers=headers)
        else:
            return {"error": f"Unsupported HTTP method: {method}"}

        return {
            "status_code": response.status_code,
            "headers": dict(response.headers),
            "body": response.text[:500]  # limit to 500 chars
        }
    except Exception as e:
        return {"error": str(e)}

@router.get("/http_request_test")
def http_request_test(url: str):
    try:
        # Ensure scheme
        if not url.startswith("http://") and not url.startswith("https://"):
            url = "http://" + url

        response = requests.get(url)
        return {
            "status_code": response.status_code,
            "headers": dict(response.headers),
            "body": response.text[:200],  # smaller preview
        }
    except Exception as e:
        return {"error": str(e)}