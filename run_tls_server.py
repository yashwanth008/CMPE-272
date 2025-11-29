import http.server
import ssl
import os

# Configuration
PORT = 8443
CERT_FILE = 'pki/server/server.crt'
KEY_FILE = 'pki/server/server.key'

# Check if keys exist
if not os.path.exists(CERT_FILE) or not os.path.exists(KEY_FILE):
    print(f"Error: Certificate files not found.")
    print(f"Please run 'pki_setup.sh' first to generate {CERT_FILE} and {KEY_FILE}")
    exit(1)

# Define the handler to serve files
class SimpleHandler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        # Send a simple HTML response for testing
        self.send_response(200)
        self.send_header('Content-type', 'text/html')
        self.end_headers()
        html_content = b"""
        <html>
        <head><title>Secure Server Test</title></head>
        <body style="font-family: sans-serif; text-align: center; padding: 50px;">
            <h1 style="color: green;">Secure Connection Established!</h1>
            <p>This server is running over HTTPS using a custom PKI certificate.</p>
            <hr>
            <p><i>Certificate: Verified Signed by SigningCA</i></p>
        </body>
        </html>
        """
        self.wfile.write(html_content)

# Create the server object
httpd = http.server.HTTPServer(('localhost', PORT), SimpleHandler)

# Create an SSL context
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.load_cert_chain(certfile=CERT_FILE, keyfile=KEY_FILE)

# Wrap the socket with SSL
httpd.socket = context.wrap_socket(httpd.socket, server_side=True)

print(f"==================================================")
print(f" SECURE SERVER STARTED")
print(f"==================================================")
print(f" Address: https://localhost:{PORT}")
print(f"--------------------------------------------------")
print(f" NOTE: Your browser will warn you that the certificate")
print(f" is not trusted. This is NORMAL because your Root CA")
print(f" is not installed in the browser. Click 'Advanced' ->")
print(f" 'Proceed to localhost' to see the page.")
print(f"==================================================")
print(f" Press Ctrl+C to stop.")

httpd.serve_forever()