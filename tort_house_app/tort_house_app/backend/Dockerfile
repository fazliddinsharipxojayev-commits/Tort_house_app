FROM node:22-alpine

WORKDIR /app
COPY backend/package.json backend/package-lock.json ./
RUN npm ci --omit=dev
COPY backend/src ./src
COPY backend/sql ./sql

ENV NODE_ENV=production
EXPOSE 8080
CMD ["npm", "start"]
