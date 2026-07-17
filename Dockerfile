# Dockerfile for Dishorde (https://github.com/LakeYS/Dishorde)
#
# This expects Dishorde's actual source files (index.js, package.json,
# lib/, config.json, etc.) to already be sitting in this same folder
# before you build — see README.md in this project for how to fetch them.

FROM node:20-alpine

WORKDIR /app

# Copy dependency manifest first so Docker can cache the npm install layer
COPY package.json package-lock.json* ./
RUN npm install --omit=dev

# Now copy the rest of Dishorde's source
COPY . .

CMD ["node", "index.js"]
