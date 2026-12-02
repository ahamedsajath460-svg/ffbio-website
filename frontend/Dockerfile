FROM ghcr.io/cirruslabs/flutter:3.24.5 AS build
WORKDIR /app
COPY pubspec.yaml ./
RUN flutter pub get
COPY . .
RUN flutter pub get && flutter test \
 && flutter build web --release --no-web-resources-cdn --dart-define=API_BASE=/api/v1

FROM nginx:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /usr/share/nginx/html
EXPOSE 80
