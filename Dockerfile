FROM nginx:1.31.11@sha256:cacb487b866d9ff19a3c0080eff3cd5279eb9fdf7cb87a8d7b2a48670c558d05

# Elimina la configuración por defecto de nginx y sus páginas de ejemplo
RUN rm /etc/nginx/conf.d/default.conf /usr/share/nginx/html/*

# Copia la configuración de nginx.conf
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copia solo los archivos del sitio al directorio de nginx
COPY *.html /usr/share/nginx/html/
COPY js/ /usr/share/nginx/html/js/
COPY styles/ /usr/share/nginx/html/styles/
COPY images/ /usr/share/nginx/html/images/

EXPOSE 80