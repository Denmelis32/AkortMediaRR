cat > add_to_existing.sh << 'EOF'
#!/bin/bash

echo "🚀 ДОБАВЛЕНИЕ НОВЫХ ЭНДПОИНТОВ К СУЩЕСТВУЮЩЕЙ СПЕЦИФИКАЦИИ"
echo "========================================================"

GATEWAY_ID="d5d8ck5m5sp3s32ve64i"

echo "📥 Загружаю текущую спецификацию..."
yc serverless api-gateway get $GATEWAY_ID --format=json > current_gateway.json

# Извлекаем OpenAPI спецификацию
jq '.spec.openapi_spec' current_gateway.json > current_openapi.json

if [ ! -s current_openapi.json ]; then
    echo "❌ Не удалось получить OpenAPI спецификацию"
    exit 1
fi

echo "✅ Текущая спецификация получена"

# Добавляем новые пути к существующей спецификации
echo "🔄 Добавляю новые пути..."

# Создаем временный файл с новыми путями в формате JSON
cat > new_paths.json << 'NEWPATHS'
{
  "/chats/private": {
    "options": {
      "x-yc-apigateway-integration": {
        "type": "dummy",
        "content": {
          "*": "CORS"
        },
        "http_code": 200,
        "http_headers": {
          "Access-Control-Allow-Origin": "*",
          "Access-Control-Allow-Methods": "GET,POST,PUT,DELETE,OPTIONS,PATCH",
          "Access-Control-Allow-Headers": "Content-Type,Authorization,X-Requested-With,Accept",
          "Access-Control-Allow-Credentials": "true",
          "Access-Control-Max-Age": "86400"
        }
      },
      "responses": {
        "200": {
          "description": "CORS preflight response"
        }
      }
    },
    "post": {
      "x-yc-apigateway-integration": {
        "type": "cloud_functions",
        "function_id": "d4e0csp62k4o2hnkhqd5",
        "service_account_id": "ajefmqoui2aero7phlq6",
        "payload_format_version": "1.0"
      },
      "summary": "Create or get private chat",
      "parameters": [
        {
          "name": "Authorization",
          "in": "header",
          "required": true,
          "schema": {
            "type": "string"
          }
        }
      ],
      "requestBody": {
        "required": true,
        "content": {
          "application/json": {
            "schema": {
              "type": "object",
              "properties": {
                "other_user_id": {
                  "type": "string",
                  "description": "ID of the other user for private chat"
                }
              },
              "required": ["other_user_id"]
            }
          }
        }
      },
      "responses": {
        "200": {
          "description": "Chat already exists"
        },
        "201": {
          "description": "Chat created successfully"
        },
        "400": {
          "description": "Bad request"
        },
        "401": {
          "description": "Unauthorized"
        },
        "403": {
          "description": "Forbidden"
        },
        "404": {
          "description": "User not found"
        }
      }
    }
  },
  "/chats/{chatId}/partner": {
    "parameters": [
      {
        "name": "chatId",
        "in": "path",
        "required": true,
        "schema": {
          "type": "string"
        }
      }
    ],
    "options": {
      "x-yc-apigateway-integration": {
        "type": "dummy",
        "content": {
          "*": "CORS"
        },
        "http_code": 200,
        "http_headers": {
          "Access-Control-Allow-Origin": "*",
          "Access-Control-Allow-Methods": "GET,POST,PUT,DELETE,OPTIONS,PATCH",
          "Access-Control-Allow-Headers": "Content-Type,Authorization,X-Requested-With,Accept",
          "Access-Control-Allow-Credentials": "true",
          "Access-Control-Max-Age": "86400"
        }
      },
      "responses": {
        "200": {
          "description": "CORS preflight response"
        }
      }
    },
    "get": {
      "x-yc-apigateway-integration": {
        "type": "cloud_functions",
        "function_id": "d4e0csp62k4o2hnkhqd5",
        "service_account_id": "ajefmqoui2aero7phlq6",
        "payload_format_version": "1.0"
      },
      "summary": "Get partner info for private chat",
      "parameters": [
        {
          "name": "Authorization",
          "in": "header",
          "required": true,
          "schema": {
            "type": "string"
          }
        }
      ],
      "responses": {
        "200": {
          "description": "Partner information retrieved"
        },
        "400": {
          "description": "Not a private chat"
        },
        "401": {
          "description": "Unauthorized"
        },
        "403": {
          "description": "Forbidden"
        },
        "404": {
          "description": "Chat not found"
        }
      }
    }
  },
  "/chats/{chatId}/typing": {
    "parameters": [
      {
        "name": "chatId",
        "in": "path",
        "required": true,
        "schema": {
          "type": "string"
        }
      }
    ],
    "options": {
      "x-yc-apigateway-integration": {
        "type": "dummy",
        "content": {
          "*": "CORS"
        },
        "http_code": 200,
        "http_headers": {
          "Access-Control-Allow-Origin": "*",
          "Access-Control-Allow-Methods": "GET,POST,PUT,DELETE,OPTIONS,PATCH",
          "Access-Control-Allow-Headers": "Content-Type,Authorization,X-Requested-With,Accept",
          "Access-Control-Allow-Credentials": "true",
          "Access-Control-Max-Age": "86400"
        }
      },
      "responses": {
        "200": {
          "description": "CORS preflight response"
        }
      }
    },
    "get": {
      "x-yc-apigateway-integration": {
        "type": "cloud_functions",
        "function_id": "d4e0csp62k4o2hnkhqd5",
        "service_account_id": "ajefmqoui2aero7phlq6",
        "payload_format_version": "1.0"
      },
      "summary": "Get typing status of chat participants",
      "parameters": [
        {
          "name": "Authorization",
          "in": "header",
          "required": false,
          "schema": {
            "type": "string"
          }
        }
      ],
      "responses": {
        "200": {
          "description": "Typing status retrieved"
        },
        "401": {
          "description": "Unauthorized"
        },
        "403": {
          "description": "Forbidden"
        },
        "404": {
          "description": "Chat not found"
        }
      }
    },
    "post": {
      "x-yc-apigateway-integration": {
        "type": "cloud_functions",
        "function_id": "d4e0csp62k4o2hnkhqd5",
        "service_account_id": "ajefmqoui2aero7phlq6",
        "payload_format_version": "1.0"
      },
      "summary": "Update user's typing status",
      "parameters": [
        {
          "name": "Authorization",
          "in": "header",
          "required": true,
          "schema": {
            "type": "string"
          }
        }
      ],
      "requestBody": {
        "required": false,
        "content": {
          "application/json": {
            "schema": {
              "type": "object",
              "properties": {
                "is_typing": {
                  "type": "boolean",
                  "default": true
                }
              }
            }
          }
        }
      },
      "responses": {
        "200": {
          "description": "Typing status updated"
        },
        "401": {
          "description": "Unauthorized"
        },
        "403": {
          "description": "Forbidden"
        },
        "404": {
          "description": "Chat not found"
        }
      }
    }
  },
  "/chats/{chatId}/read": {
    "parameters": [
      {
        "name": "chatId",
        "in": "path",
        "required": true,
        "schema": {
          "type": "string"
        }
      }
    ],
    "options": {
      "x-yc-apigateway-integration": {
        "type": "dummy",
        "content": {
          "*": "CORS"
        },
        "http_code": 200,
        "http_headers": {
          "Access-Control-Allow-Origin": "*",
          "Access-Control-Allow-Methods": "GET,POST,PUT,DELETE,OPTIONS,PATCH",
          "Access-Control-Allow-Headers": "Content-Type,Authorization,X-Requested-With,Accept",
          "Access-Control-Allow-Credentials": "true",
          "Access-Control-Max-Age": "86400"
        }
      },
      "responses": {
        "200": {
          "description": "CORS preflight response"
        }
      }
    },
    "post": {
      "x-yc-apigateway-integration": {
        "type": "cloud_functions",
        "function_id": "d4e0csp62k4o2hnkhqd5",
        service_account_id: "ajefmqoui2aero7phlq6",
        "payload_format_version": "1.0"
      },
      "summary": "Mark all messages as read in chat",
      "parameters": [
        {
          "name": "Authorization",
          "in": "header",
          "required": true,
          "schema": {
            "type": "string"
          }
        }
      ],
      "responses": {
        "200": {
          "description": "Messages marked as read"
        },
        "400": {
          "description": "Bad request"
        },
        "401": {
          "description": "Unauthorized"
        },
        "403": {
          "description": "Forbidden"
        },
        "404": {
          "description": "Chat not found"
        }
      }
    }
  },
  "/messages/{messageId}/status": {
    "parameters": [
      {
        "name": "messageId",
        "in": "path",
        "required": true,
        "schema": {
          "type": "string"
        }
      }
    ],
    "options": {
      "x-yc-apigateway-integration": {
        "type": "dummy",
        "content": {
          "*": "CORS"
        },
        "http_code": 200,
        "http_headers": {
          "Access-Control-Allow-Origin": "*",
          "Access-Control-Allow-Methods": "GET,POST,PUT,DELETE,OPTIONS,PATCH",
          Access-Control-Allow-Headers: "Content-Type,Authorization,X-Requested-With,Accept",
          "Access-Control-Allow-Credentials": "true",
          "Access-Control-Max-Age": "86400"
        }
      },
      "responses": {
        "200": {
          "description": "CORS preflight response"
        }
      }
    },
    "get": {
      "x-yc-apigateway-integration": {
        "type": "cloud_functions",
        "function_id": "d4e0csp62k4o2hnkhqd5",
        "service_account_id": "ajefmqoui2aero7phlq6",
        "payload_format_version": "1.0"
      },
      "summary": "Get message delivery and read status",
      "parameters": [
        {
          "name": "Authorization",
          "in": "header",
          "required": true,
          "schema": {
            "type": "string"
          }
        }
      ],
      "responses": {
        "200": {
          "description": "Message status retrieved"
        },
        "401": {
          "description": "Unauthorized"
        },
        "403": {
          "description": "Forbidden"
        },
        "404": {
          "description": "Message not found"
        }
      }
    }
  }
}
NEWPATHS

echo "✅ Новые пути созданы в формате JSON"

# Объединяем существующие пути с новыми
echo "🔄 Объединяю пути..."
jq --slurpfile newpaths new_paths.json '.paths += $newpaths[0]' current_openapi.json > merged_openapi.json

if [ $? -ne 0 ]; then
    echo "❌ Ошибка при объединении. Использую альтернативный метод..."
    # Альтернативный метод: создаем полный файл вручную
    cat > manual_merge.yaml << 'MANUAL'
openapi: 3.0.0
info:
  title: Projects & Media API with Feed, Chat, and Image Upload - Updated
  version: 3.1.1
  description: |
    API для системы проектов (фильмы, игры, книги и т.д.) с оценками и отзывами.
    Включает аутентификацию, управление проектами, чаты, новостную ленту и загрузку изображений.

    ### Новое в версии 3.1.1:
    - Добавлены эндпоинты для приватных чатов
    - Добавлен статус печатания (typing indicator)
    - Добавлено отслеживание статуса сообщений
    - Добавлена информация о собеседниках в приватных чатах

servers:
- url: https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net
x-yc-apigateway:
  cors:
    origin: "*"
    methods:
      - GET
      - POST
      - PUT
      - DELETE
      - OPTIONS
      - PATCH
    headers:
      - Content-Type
      - Authorization
      - X-Requested-With
      - Accept
    credentials: true
    maxAge: 86400

paths:
  /:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejjhibbqb7bv7drnsr
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: API info
      responses:
        '200':
          description: OK

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejjhibbqb7bv7drnsr
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Handle auth actions via query param
      parameters:
        - name: action
          in: query
          required: true
          schema:
            type: string
            enum: [register, login]
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
      responses:
        '200':
          description: OK

  # ==================== FEED INFO ENDPOINT ====================
  /feed/info:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get API information
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  endpoints:
                    type: array
                    items:
                      type: string
        '500':
          description: Internal Server Error

  # ==================== AUTH ENDPOINTS ====================
  /auth/register:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejjhibbqb7bv7drnsr
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Register new user
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                username:
                  type: string
                email:
                  type: string
                password:
                  type: string
                first_name:
                  type: string
                last_name:
                  type: string
                phone:
                  type: string
              required:
                - username
                - email
                - password
      responses:
        '200':
          description: OK
        '201':
          description: Created
        '400':
          description: Bad Request
        '409':
          description: Conflict
        '500':
          description: Internal Server Error

  /auth/login:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejjhibbqb7bv7drnsr
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: User login
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                email:
                  type: string
                password:
                  type: string
              required:
                - email
                - password
      responses:
        '200':
          description: OK
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '500':
          description: Internal Server Error

  /auth/me:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejjhibbqb7bv7drnsr
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get user info
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
        '401':
          description: Unauthorized
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  # ==================== IMAGE UPLOAD ENDPOINT ====================
  /feed/upload-image:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Upload image to Object Storage
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                image:
                  type: string
                  description: Base64 encoded image data with data:image/ prefix
                  example: "data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcUFhYa..."
                filename:
                  type: string
                  description: Original filename (optional)
                  example: "my-photo.jpg"
              required:
                - image
      responses:
        '200':
          description: Image uploaded successfully
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      url:
                        type: string
                        description: Public URL to uploaded image
                      key:
                        type: string
                        description: Storage key (path) in Object Storage
                      content_type:
                        type: string
                        description: MIME type of the image
                      size_bytes:
                        type: integer
                        description: Size of uploaded image in bytes
        '400':
          description: Bad Request (invalid image data, wrong format, too large, etc.)
        '401':
          description: Unauthorized
        '500':
          description: Internal Server Error

  # ==================== FEED ENDPOINTS ====================
  /feed:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get news feed (with reactions data)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
        - name: category
          in: query
          schema:
            type: string
            enum: [all, following, bookmarks, trending]
            default: all
          description: Feed category filter
        - name: sort_by
          in: query
          schema:
            type: string
            enum: [newest, popular, oldest]
            default: newest
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/FeedResponse'
        '401':
          description: Unauthorized
        '500':
          description: Internal Server Error

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Create new post (with image upload support)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                title:
                  type: string
                  maxLength: 200
                content:
                  type: string
                  minLength: 4
                  maxLength: 2000
                images:
                  type: array
                  items:
                    type: string
                  description: Array of base64 encoded images with data:image/ prefix
                  maxItems: 10
                media_urls:
                  type: array
                  items:
                    type: string
                  description: Array of already uploaded image URLs
                  maxItems: 10
                hashtags:
                  type: array
                  items:
                    type: string
                  maxItems: 10
                visibility:
                  type: string
                  enum: [public, followers, private]
                  default: public
              required:
                - content
      responses:
        '201':
          description: Created
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      post:
                        $ref: '#/components/schemas/Post'
                      uploaded_images:
                        type: array
                        items:
                          type: object
                          properties:
                            url:
                              type: string
                            key:
                              type: string
                            size:
                              type: integer
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '500':
          description: Internal Server Error

  /feed/posts:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get news feed (alternative path)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
        - name: category
          in: query
          schema:
            type: string
            enum: [all, following, bookmarks, trending]
            default: all
          description: Feed category filter
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/FeedResponse'
        '401':
          description: Unauthorized
        '500':
          description: Internal Server Error

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Create new post (alternative path)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/CreatePostRequest'
      responses:
        '201':
          description: Created
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    $ref: '#/components/schemas/Post'
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '500':
          description: Internal Server Error

  # ==================== BACKWARD COMPATIBLE LIKE ENDPOINT ====================
  /feed/like:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response
    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Like/unlike a post
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                post_id:
                  type: string
              required:
                - post_id
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      post_id:
                        type: string
                      liked:
                        type: boolean
                      likes_count:
                        type: integer
                      action:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/comments/like:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response
    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Like/unlike a comment
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                comment_id:
                  type: string
              required:
                - comment_id
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      comment_id:
                        type: string
                      liked:
                        type: boolean
                      likes_count:
                        type: integer
                      action:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/comments:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get post comments
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: post_id
          in: query
          required: true
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 200
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/CommentsResponse'
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Create comment
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                post_id:
                  type: string
                content:
                  type: string
                  minLength: 1
                  maxLength: 1000
                parent_comment_id:
                  type: string
              required:
                - post_id
                - content
      responses:
        '201':
          description: Created
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    $ref: '#/components/schemas/Comment'
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/repost:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Repost a post with optional comment
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                original_post_id:
                  type: string
                comment:
                  type: string
                  maxLength: 1000
                show_original:
                  type: boolean
                  default: true
              required:
                - original_post_id
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/Repost'
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/reposts:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get reposts of a post
      parameters:
        - name: post_id
          in: query
          required: true
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: array
                    items:
                      $ref: '#/components/schemas/Repost'
        '400':
          description: Bad Request
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/notifications:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get user notifications
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
        - name: unread_only
          in: query
          schema:
            type: boolean
            default: false
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      notifications:
                        type: array
                        items:
                          $ref: '#/components/schemas/Notification'
                      total:
                        type: integer
                      unread_count:
                        type: integer
        '401':
          description: Unauthorized
        '500':
          description: Internal Server Error

  /feed/notifications/read:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Mark notifications as read
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        content:
          application/json:
            schema:
              type: object
              properties:
                notification_id:
                  type: string
                mark_all:
                  type: boolean
                  default: false
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      marked_count:
                        type: integer
        '401':
          description: Unauthorized
        '500':
          description: Internal Server Error

  /feed/hashtags:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get trending hashtags
      parameters:
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: period
          in: query
          schema:
            type: string
            enum: [daily, weekly, monthly]
            default: daily
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      hashtags:
                        type: array
                        items:
                          $ref: '#/components/schemas/Hashtag'
        '500':
          description: Internal Server Error

  /feed/hashtags/{hashtag}:
    parameters:
      - name: hashtag
        in: path
        required: true
        schema:
          type: string

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get posts by hashtag
      parameters:
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/FeedResponse'
        '400':
          description: Bad Request
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/bookmarks:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get user bookmarks
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: folder
          in: query
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/FeedResponse'
        '401':
          description: Unauthorized
        '500':
          description: Internal Server Error

  /feed/posts/{post_id}:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    parameters:
      - name: post_id
        in: path
        required: true
        schema:
          type: string

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get specific post (with reactions data)
      parameters:
        - name: Authorization
          in: header
          required: false
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/Post'
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

    put:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Update post
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/CreatePostRequest'
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/Post'
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

    delete:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Delete post
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/search:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Search posts and users
      parameters:
        - name: q
          in: query
          required: true
          schema:
            type: string
        - name: type
          in: query
          schema:
            type: string
            enum: [posts, users, hashtags]
            default: posts
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      posts:
                        type: array
                        items:
                          $ref: '#/components/schemas/Post'
                      users:
                        type: array
                        items:
                          $ref: '#/components/schemas/UserShort'
                      hashtags:
                        type: array
                        items:
                          $ref: '#/components/schemas/Hashtag'
                      total:
                        type: integer
        '400':
          description: Bad Request
        '500':
          description: Internal Server Error

  # ==================== FOLLOWERS ENDPOINTS ====================
  /feed/follow:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Follow/unfollow user
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                target_user_id:
                  type: string
                action:
                  type: string
                  enum: [follow, unfollow, toggle]
                  default: toggle
              required:
                - target_user_id
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/FollowResponse'
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/followers:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get user followers/following
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: user_id
          in: query
          schema:
            type: string
          description: Target user ID (defaults to current user)
        - name: mode
          in: query
          schema:
            type: string
            enum: [followers, following]
            default: followers
          description: Get followers or following list
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 200
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/FollowersResponse'
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/bookmark:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Bookmark/unbookmark post
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                post_id:
                  type: string
                action:
                  type: string
                  enum: [bookmark, unbookmark, toggle]
                  default: toggle
                folder:
                  type: string
                  default: general
                notes:
                  type: string
              required:
                - post_id
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/BookmarkResponse'
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/profile/{user_id}:
    parameters:
      - name: user_id
        in: path
        required: true
        schema:
          type: string

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get user profile
      parameters:
        - name: Authorization
          in: header
          required: false
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/ProfileResponse'
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/profile:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get user profile by query param
      parameters:
        - name: Authorization
          in: header
          required: false
          schema:
            type: string
        - name: user_id
          in: query
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/ProfileResponse'
        '400':
          description: Bad Request
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /feed/trending:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4ejm75r15c1141lj3f4
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get trending content
      parameters:
        - name: Authorization
          in: header
          required: false
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 10
            maximum: 50
        - name: period
          in: query
          schema:
            type: string
            enum: [daily, weekly, monthly]
            default: daily
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/TrendingResponse'
        '500':
          description: Internal Server Error

  # ==================== PROJECTS ENDPOINTS ====================
  /projects:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e6mg6l26ofpi6r57at
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get list of projects with filtering
      parameters:
        - name: page
          in: query
          schema:
            type: integer
            default: 1
            minimum: 1
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: type_id
          in: query
          schema:
            type: integer
          description: Filter by project type
        - name: category_id
          in: query
          schema:
            type: integer
          description: Filter by category
        - name: status
          in: query
          schema:
            type: string
            enum: [active, draft, archived]
            default: active
        - name: search
          in: query
          schema:
            type: string
          description: Search in title
        - name: sort_by
          in: query
          schema:
            type: string
            enum: [created_at, rating, views, likes, title]
            default: created_at
        - name: sort_order
          in: query
          schema:
            type: string
            enum: [asc, desc]
            default: desc
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      projects:
                        type: array
                        items:
                          $ref: '#/components/schemas/ProjectCard'
                      pagination:
                        $ref: '#/components/schemas/Pagination'
        '500':
          description: Internal Server Error

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e6mg6l26ofpi6r57at
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Create new project (requires authentication)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                title:
                  type: string
                slug:
                  type: string
                short_description:
                  type: string
                full_description:
                  type: string
                type_id:
                  type: integer
                poster_url:
                  type: string
                cover_url:
                  type: string
                website_url:
                  type: string
                release_date:
                  type: string
                  format: date
                platform:
                  type: string
                developer:
                  type: string
                publisher:
                  type: string
                duration:
                  type: integer
                file_size:
                  type: string
                language:
                  type: string
                age_rating:
                  type: string
                price:
                  type: number
                is_free:
                  type: boolean
                categories:
                  type: array
                  items:
                    type: integer
                media:
                  type: array
                  items:
                    $ref: '#/components/schemas/MediaItem'
              required:
                - title
                - type_id
      responses:
        '201':
          description: Created
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      project_id:
                        type: string
                      slug:
                        type: string
                      title:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '409':
          description: Conflict
        '500':
          description: Internal Server Error

  /projects/{slug}:
    parameters:
      - name: slug
        in: path
        required: true
        schema:
          type: string
        description: Project slug

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e6mg6l26ofpi6r57at
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get project details
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      project:
                        $ref: '#/components/schemas/ProjectDetail'
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /projects/{slug}/rate:
    parameters:
      - name: slug
        in: path
        required: true
        schema:
          type: string
        description: Project slug

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e6mg6l26ofpi6r57at
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Rate project (1-10)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                rating:
                  type: integer
                  minimum: 1
                  maximum: 10
                review_title:
                  type: string
                review_text:
                  type: string
                pros:
                  type: string
                cons:
                  type: string
                is_recommended:
                  type: boolean
              required:
                - rating
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      rating:
                        type: integer
                      average_rating:
                        type: number
                      total_ratings:
                        type: integer
                      project_id:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '404':
          description: Not Found
        '500':
          description: Internal Server Error

  /project-types:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e6mg6l26ofpi6r57at
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get project types
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      types:
                        type: array
                        items:
                          $ref: '#/components/schemas/ProjectType'
        '500':
          description: Internal Server Error

  /categories:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e6mg6l26ofpi6r57at
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get categories
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      categories:
                        type: array
                        items:
                          $ref: '#/components/schemas/Category'
        '500':
          description: Internal Server Error

  # ==================== CHAT ENDPOINTS ====================
  /debug:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Debug endpoint to check authentication and database
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  debug:
                    type: object
                    properties:
                      headers:
                        type: object
                      user_id_extracted:
                        type: string
                      jwt_secret_in_env:
                        type: boolean
                      path:
                        type: string
                      method:
                        type: string

  /test:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Test endpoint to verify API is working
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string

  # ==================== CHANNELS ENDPOINTS ====================
  /channels:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get public channels (no auth required)
      parameters:
        - name: category
          in: query
          schema:
            type: string
            description: Filter by category
        - name: search
          in: query
          schema:
            type: string
            description: Search in name/description
        - name: type
          in: query
          schema:
            type: string
            enum: [all, group, channel]
            default: all
            description: Filter by chat type
        - name: sort_by
          in: query
          schema:
            type: string
            enum: [popular, recent, name, created]
            default: popular
            description: Sort order
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      chats:
                        type: array
                        items:
                          $ref: '#/components/schemas/PublicChat'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Create a new channel (requires auth)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              required:
                - name
              properties:
                name:
                  type: string
                  description: Channel name
                description:
                  type: string
                  description: Channel description
                category:
                  type: string
                  default: general
                is_public:
                  type: boolean
                  default: true
                max_members:
                  type: integer
                  default: 10000
                tags:
                  type: array
                  items:
                    type: string
                settings:
                  type: object
                  properties:
                    can_members_post:
                      type: boolean
                      default: false
                    post_approval_required:
                      type: boolean
                      default: false
                    allow_comments:
                      type: boolean
                      default: true
      responses:
        '201':
          description: Channel created successfully
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      channel_id:
                        type: string
                      channel_link:
                        type: string
        '401':
          description: Unauthorized
        '400':
          description: Bad Request

  /channels/popular:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get popular channels (no auth required)
      parameters:
        - name: category
          in: query
          schema:
            type: string
            description: Filter by category
        - name: type
          in: query
          schema:
            type: string
            enum: [channel, group, all]
            default: channel
            description: Filter by chat type
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 50
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      chats:
                        type: array
                        items:
                          $ref: '#/components/schemas/PopularChat'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer

  /channels/link/{link}:
    parameters:
      - name: link
        in: path
        required: true
        schema:
          type: string
        description: Channel link/slug

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get channel info by link (no auth required)
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/ChannelInfo'
        '404':
          description: Channel not found

  /fix/channel-users:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Fix all existing channel system users (admin only)
      description: |
        Creates or updates system users for all existing channels.
        Only accessible to administrators.
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
          description: Bearer token with admin privileges
      responses:
        '200':
          description: Channel users fixed successfully
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      fixed:
                        type: integer
                        description: Number of channel users fixed
                      total_channels:
                        type: integer
                        description: Total number of channels processed
                      errors:
                        type: array
                        items:
                          type: string
                        description: List of errors (if any)
        '401':
          description: Unauthorized (no token or invalid token)
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  error:
                    type: string
        '403':
          description: Forbidden (user is not an administrator)
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  error:
                    type: string
        '500':
          description: Internal server error
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  error:
                    type: string
  /channels/{channel_id}/subscribe:
    parameters:
      - name: channel_id
        in: path
        required: true
        schema:
          type: string
        description: Channel ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Subscribe to channel (requires auth)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: Subscribed successfully
        '401':
          description: Unauthorized
        '404':
          description: Channel not found
        '403':
          description: Channel is full or not public

  /channels/{channel_id}/unsubscribe:
    parameters:
      - name: channel_id
        in: path
        required: true
        schema:
          type: string
        description: Channel ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Unsubscribe from channel (requires auth)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: Unsubscribed successfully
        '401':
          description: Unauthorized
        '400':
          description: Not subscribed

  /channels/{channel_id}/subscribers:
    parameters:
      - name: channel_id
        in: path
        required: true
        schema:
          type: string
        description: Channel ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get channel subscribers (requires auth for private channels)
      parameters:
        - name: Authorization
          in: header
          required: false
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      subscribers:
                        type: array
                        items:
                          $ref: '#/components/schemas/Subscriber'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Channel not found

  /channels/search:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Search channels (no auth required)
      parameters:
        - name: q
          in: query
          required: true
          schema:
            type: string
            minLength: 2
          description: Search query
        - name: category
          in: query
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 50
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      channels:
                        type: array
                        items:
                          $ref: '#/components/schemas/ChannelSearchResult'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
        '400':
          description: Bad Request (search query too short)

  /channels/categories:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get channel categories (no auth required)
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      categories:
                        type: array
                        items:
                          $ref: '#/components/schemas/Category'
                      total_categories:
                        type: integer

  /channels/featured:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get featured/verified channels (no auth required)
      parameters:
        - name: limit
          in: query
          schema:
            type: integer
            default: 10
            maximum: 50
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      channels:
                        type: array
                        items:
                          $ref: '#/components/schemas/FeaturedChannel'
                      total:
                        type: integer

  /chats/public:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get public chats (alternative path)
      parameters:
        - name: category
          in: query
          schema:
            type: string
            description: Filter by category
        - name: search
          in: query
          schema:
            type: string
            description: Search in name/description
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      chats:
                        type: array
                        items:
                          $ref: '#/components/schemas/PublicChat'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer

  /public/chats:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get public chats (alias for /channels)
      parameters:
        - name: category
          in: query
          schema:
            type: string
        - name: search
          in: query
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      chats:
                        type: array
                        items:
                          $ref: '#/components/schemas/PublicChat'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer

  /popular/chats:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get popular chats
      parameters:
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 50
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
        - name: category
          in: query
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      chats:
                        type: array
                        items:
                          $ref: '#/components/schemas/PublicChat'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer

  /chats:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get user chats (requires authentication)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: type
          in: query
          schema:
            type: string
            enum: [all, private, group, channel]
            default: all
            description: Filter by chat type
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      chats:
                        type: array
                        items:
                          $ref: '#/components/schemas/Chat'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
        '401':
          description: Unauthorized

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Create new chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/ChatCreateRequest'
      responses:
        '201':
          description: Created
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      chat_id:
                        type: string
                      name:
                        type: string
                      type:
                        type: string
                      is_public:
                        type: boolean
                      category:
                        type: string
                      created_at:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found
        '409':
          description: Conflict

  /chats/{chatId}:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get chat info
      parameters:
        - name: Authorization
          in: header
          required: false
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/ChatDetail'
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

    delete:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Leave chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/join:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Join public chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      chat_id:
                        type: string
                      joined_at:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/leave:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Leave chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/messages:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get chat messages
      parameters:
        - name: Authorization
          in: header
          required: false
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
        - name: last_message_time
          in: query
          schema:
            type: string
            format: date-time
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/MessagesResponse'
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Send message to chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/MessageSendRequest'
      responses:
        '201':
          description: Created
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      id:
                        type: string
                      chat_id:
                        type: string
                      sender_id:
                        type: string
                      content:
                        type: string
                      message_type:
                        type: string
                      created_at:
                        type: string
                        format: date-time
                      reply_to:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '429':
          description: Too Many Requests

  /chats/{chatId}/messages/search:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Search messages in chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                search_term:
                  type: string
                  minLength: 2
                limit:
                  type: integer
                  default: 50
                  maximum: 100
                offset:
                  type: integer
                  default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      messages:
                        type: array
                        items:
                          $ref: '#/components/schemas/Message'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
                      search_term:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

  /chats/{chatId}/messages/by-date:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get messages by date
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: date
          in: query
          required: true
          schema:
            type: string
            format: date
            pattern: '^\d{4}-\d{2}-\d{2}$'
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      messages:
                        type: array
                        items:
                          $ref: '#/components/schemas/Message'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
                      date:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

  /chats/{chatId}/messages/by-type:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get messages by type
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: type
          in: query
          required: true
          schema:
            type: string
            enum: [text, image, video, audio, file]
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      messages:
                        type: array
                        items:
                          $ref: '#/components/schemas/Message'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
                      message_type:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

  /chats/{chatId}/read:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Mark messages as read
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: false
        content:
          application/json:
            schema:
              type: object
              properties:
                message_ids:
                  type: array
                  items:
                    type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      marked_at:
                        type: string
                        format: date-time
                      marked_count:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

  /chats/{chatId}/pin:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Pin message in chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                message_id:
                  type: string
                reason:
                  type: string
                  maxLength: 255
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      pin_id:
                        type: string
                      message_id:
                        type: string
                      pinned_at:
                        type: string
                        format: date-time
                      pinned_by:
                        type: string
                      reason:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/unpin:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Unpin message in chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: false
        content:
          application/json:
            schema:
              type: object
              properties:
                message_id:
                  type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      unpinned_at:
                        type: string
                        format: date-time
                      unpinned_by:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

  /chats/{chatId}/invite:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Invite users to chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                user_ids:
                  type: array
                  items:
                    type: string
                  minItems: 1
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      invited:
                        type: array
                        items:
                          type: string
                      failed:
                        type: array
                        items:
                          type: object
                      total_invited:
                        type: integer
                      total_failed:
                        type: integer
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/remove:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    delete:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Remove user from chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                user_id:
                  type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      removed_user_id:
                        type: string
                      removed_by:
                        type: string
                      timestamp:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/role:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    put:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Change user role
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                user_id:
                  type: string
                role:
                  type: string
                  enum: [owner, admin, moderator, member]
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      user_id:
                        type: string
                      old_role:
                        type: string
                      new_role:
                        type: string
                      changed_by:
                        type: string
                      timestamp:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/participants:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get chat participants
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      participants:
                        type: array
                        items:
                          $ref: '#/components/schemas/Participant'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
                      chat_id:
                        type: string
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

  /chats/{chatId}/ban:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Ban user from chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                user_id:
                  type: string
                reason:
                  type: string
                duration_days:
                  type: integer
                  default: 0
                  description: 0 = permanent ban
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      ban_id:
                        type: string
                      user_id:
                        type: string
                      banned_by:
                        type: string
                      reason:
                        type: string
                      duration_days:
                        type: integer
                      expires_at:
                        type: string
                        format: date-time
                      timestamp:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/unban:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Unban user from chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                user_id:
                  type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      user_id:
                        type: string
                      unbanned_by:
                        type: string
                      timestamp:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/banned:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get banned users
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      banned_users:
                        type: array
                        items:
                          $ref: '#/components/schemas/BannedUser'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

  /chats/{chatId}/mute:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Mute user in chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                user_id:
                  type: string
                reason:
                  type: string
                duration_minutes:
                  type: integer
                  default: 60
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      mute_id:
                        type: string
                      user_id:
                        type: string
                      muted_by:
                        type: string
                      reason:
                        type: string
                      duration_minutes:
                        type: integer
                      expires_at:
                        type: string
                        format: date-time
                      timestamp:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/upload:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Upload file to chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                file_name:
                  type: string
                file_type:
                  type: string
                  enum: [image, video, audio, document, other]
                file_url:
                  type: string
                file_size:
                  type: integer
                mime_type:
                  type: string
                thumbnail_url:
                  type: string
                duration:
                  type: integer
                width:
                  type: integer
                height:
                  type: integer
                description:
                  type: string
      responses:
        '201':
          description: Created
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      file_id:
                        type: string
                      file_name:
                        type: string
                      file_type:
                        type: string
                      file_url:
                        type: string
                      file_size:
                        type: integer
                      uploaded_by:
                        type: string
                      created_at:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

  /chats/{chatId}/media:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get chat media files
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: type
          in: query
          schema:
            type: string
            enum: [all, image, video, audio, document, other]
            default: all
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      files:
                        type: array
                        items:
                          $ref: '#/components/schemas/File'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
                      file_type:
                        type: string
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

  /chats/{chatId}/file:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    delete:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Delete file from chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                file_id:
                  type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      file_id:
                        type: string
                      deleted_by:
                        type: string
                      deleted_at:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/updates:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get chat updates since last visit
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      new_messages:
                        type: integer
                      new_participants:
                        type: integer
                      new_reactions:
                        type: integer
                      last_update:
                        type: string
                        format: date-time
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

  /chats/{chatId}/stats:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get chat statistics
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/ChatStats'
        '401':
          description: Unauthorized
        '403':
          description: Forbidden

  /chats/{chatId}/settings:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    put:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Update chat settings
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                settings:
                  type: object
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      chat_id:
                        type: string
                      settings:
                        type: object
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chatId}/notifications:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    put:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Update notification settings
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                notify_messages:
                  type: boolean
                notify_mentions:
                  type: boolean
                notify_reactions:
                  type: boolean
                mute_until:
                  type: string
                  format: date-time
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      chat_id:
                        type: string
                      user_id:
                        type: string
                      notify_messages:
                        type: boolean
                      mute_until:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /chats/{chat_id}/avatar:
    parameters:
      - name: chat_id
        in: path
        required: true
        schema:
          type: string
        description: Chat ID
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    put:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Update chat avatar
      security:
        - jwtAuth: []  # ← Здесь используется jwtAuth
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              required:
                - avatar_url
              properties:
                avatar_url:
                  type: string
                  description: Public URL of the uploaded avatar
                file_name:
                  type: string
                  description: Original file name
                file_size:
                  type: integer
                  description: File size in bytes
      responses:
        '200':
          description: Avatar updated successfully
        '403':
          description: No permission to update chat avatar
        '404':
          description: Chat not found

    delete:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Remove chat avatar
      security:
        - jwtAuth: []  # ← Здесь тоже используется jwtAuth
      responses:
        '200':
          description: Avatar removed successfully
        '403':
          description: No permission to remove chat avatar
        '404':
          description: Chat not found

  /chats/{chat_id}/photos/upload-url:
    parameters:
      - name: chat_id
        in: path
        required: true
        schema:
          type: string
        description: Chat ID
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Generate upload URL for message photos
      security:
        - jwtAuth: []
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              required:
                - file_name
              properties:
                file_name:
                  type: string
                  description: Name of the photo file
                  example: "photo.jpg"
                content_type:
                  type: string
                  description: MIME type of the file
                  default: "image/jpeg"
                  example: "image/jpeg"
      responses:
        '200':
          description: Upload URL generated successfully
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      upload_url:
                        type: string
                        description: Presigned URL for uploading photo
                      public_url:
                        type: string
                        description: Public URL after upload
                      expires_in:
                        type: integer
                        description: URL expiration time in seconds
        '403':
          description: No permission to upload photos or user is muted
        '404':
          description: Chat not found
        '500':
          description: File upload service unavailable

  /chats/{chat_id}/avatar/upload:
    parameters:
      - name: chat_id
        in: path
        required: true
        schema:
          type: string
        description: Chat ID
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Generate upload URL for chat avatar
      security:
        - jwtAuth: []
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              required:
                - file_name
              properties:
                file_name:
                  type: string
                  description: Name of the file to upload
                  example: "avatar.jpg"
                content_type:
                  type: string
                  description: MIME type of the file
                  default: "image/jpeg"
                  example: "image/jpeg"
      responses:
        '200':
          description: Upload URL generated successfully
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      upload_url:
                        type: string
                        description: Presigned URL for uploading
                      public_url:
                        type: string
                        description: Public URL after upload
                      expires_in:
                        type: integer
                        description: URL expiration time in seconds
        '403':
          description: No permission to upload avatar
        '404':
          description: Chat not found
        '500':
          description: File upload service unavailable

  /chats/{chatId}/online:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string
        description: Chat ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get online status of participants
      parameters:
        - name: chatId
          in: path
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      online_users:
                        type: array
                        items:
                          $ref: '#/components/schemas/OnlineUser'
                      total_online:
                        type: integer
                      total_participants:
                        type: integer

  /messages/{messageId}/edit:
    parameters:
      - name: messageId
        in: path
        required: true
        schema:
          type: string
        description: Message ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    put:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Edit message
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                content:
                  type: string
                  minLength: 1
                  maxLength: 5000
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      message_id:
                        type: string
                      edited_at:
                        type: string
                        format: date-time
                      edit_count:
                        type: integer
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /messages/{messageId}/delete:
    parameters:
      - name: messageId
        in: path
        required: true
        schema:
          type: string
        description: Message ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    delete:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Delete message
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      message_id:
                        type: string
                      deleted_at:
                        type: string
                        format: date-time
                      deleted_by:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /messages/{messageId}/react:
    parameters:
      - name: messageId
        in: path
        required: true
        schema:
          type: string
        description: Message ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Add reaction to message
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                reaction:
                  type: string
                  minLength: 1
                  maxLength: 10
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      reaction_id:
                        type: string
                      message_id:
                        type: string
                      reaction:
                        type: string
                      added_at:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found
        '409':
          description: Conflict

  /messages/{messageId}/unreact:
    parameters:
      - name: messageId
        in: path
        required: true
        schema:
          type: string
        description: Message ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Remove reaction from message
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: false
        content:
          application/json:
            schema:
              type: object
              properties:
                reaction:
                  type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      message_id:
                        type: string
                      reaction:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /messages/{messageId}/bookmark:
    parameters:
      - name: messageId
        in: path
        required: true
        schema:
          type: string
        description: Message ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Bookmark message
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: false
        content:
          application/json:
            schema:
              type: object
              properties:
                title:
                  type: string
                notes:
                  type: string
      responses:
        '201':
          description: Created
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      bookmark_id:
                        type: string
                      message_id:
                        type: string
                      chat_id:
                        type: string
                      title:
                        type: string
                      created_at:
                        type: string
                        format: date-time
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found
        '409':
          description: Conflict

  /files/{fileId}:
    parameters:
      - name: fileId
        in: path
        required: true
        schema:
          type: string
        description: File ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get file info
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/FileDetail'
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found

  /bookmarks:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get user bookmarks
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      bookmarks:
                        type: array
                        items:
                          $ref: '#/components/schemas/Bookmark'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
        '401':
          description: Unauthorized

  /bookmarks/{bookmarkId}:
    parameters:
      - name: bookmarkId
        in: path
        required: true
        schema:
          type: string
        description: Bookmark ID

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    delete:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Remove bookmark
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      bookmark_id:
                        type: string
        '401':
          description: Unauthorized
        '404':
          description: Not Found

  /search/users:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Search users
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: q
          in: query
          required: true
          schema:
            type: string
            minLength: 2
        - name: limit
          in: query
          schema:
            type: integer
            default: 20
            maximum: 50
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      users:
                        type: array
                        items:
                          $ref: '#/components/schemas/UserSearchResult'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
                      search_term:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized

  /search/global:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Global search across all chats
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: q
          in: query
          required: true
          schema:
            type: string
            minLength: 2
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      results:
                        type: array
                        items:
                          $ref: '#/components/schemas/SearchResult'
                      total:
                        type: integer
                      limit:
                        type: integer
                      offset:
                        type: integer
                      search_term:
                        type: string
        '400':
          description: Bad Request
        '401':
          description: Unauthorized

  /stats/user:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get user statistics
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/UserStats'
        '401':
          description: Unauthorized

  /stats/unread:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get unread messages count
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      total_unread:
                        type: integer
                      chats:
                        type: array
                        items:
                          type: object
                          properties:
                            chat_id:
                              type: string
                            unread_count:
                              type: integer
        '401':
          description: Unauthorized

  /notifications/mark-all-read:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Mark all messages as read
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  message:
                    type: string
                  data:
                    type: object
                    properties:
                      marked_at:
                        type: string
                        format: date-time
                      user_id:
                        type: string
        '401':
          description: Unauthorized

  /profile:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,PATCH,DELETE,OPTIONS'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e26bggicvhj475m1g0
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get user profile
      responses:
        '200':
          description: User profile data
        '401':
          description: Unauthorized

    patch:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e26bggicvhj475m1g0
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Update user profile
      responses:
        '200':
          description: Profile updated
        '400':
          description: Validation error
        '401':
          description: Unauthorized

    delete:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e26bggicvhj475m1g0
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Delete user profile
      responses:
        '200':
          description: Profile deleted
        '401':
          description: Unauthorized
  /profile/avatar:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'DELETE,OPTIONS'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    delete:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e26bggicvhj475m1g0
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Delete avatar
      responses:
        '200':
          description: Avatar deleted
        '401':
          description: Unauthorized

  /profile/avatar/upload:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'POST,OPTIONS'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e26bggicvhj475m1g0
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Upload avatar via Base64
      responses:
        '200':
          description: Avatar uploaded
        '400':
          description: Validation error
        '401':
          description: Unauthorized

  /profile/avatar/url:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'POST,PUT,PATCH,OPTIONS'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e26bggicvhj475m1g0
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Set avatar URL
      responses:
        '200':
          description: Avatar URL set
        '400':
          description: Validation error
        '401':
          description: Unauthorized


  /profile/avatar/upload-url:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,OPTIONS'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e26bggicvhj475m1g0
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get presigned upload URL
      responses:
        '200':
          description: Upload URL generated
        '401':
          description: Unauthorized

  /profile/password:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'PUT,POST,OPTIONS'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    put:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e26bggicvhj475m1g0
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Change password
      responses:
        '200':
          description: Password changed
        '400':
          description: Validation error
        '401':
          description: Unauthorized

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e26bggicvhj475m1g0
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Change password (alternative)
      responses:
        '200':
          description: Password changed
        '401':
          description: Unauthorized

  /test-users:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Test users database access
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    type: object
                    properties:
                      users:
                        type: array
                        items:
                          type: object
                          properties:
                            id:
                              type: string
                            username:
                              type: string
                            email:
                              type: string
                            first_name:
                              type: string
                            last_name:
                              type: string
                            avatar_url:
                              type: string
                      count:
                        type: integer
                      message:
                        type: string
        '401':
          description: Unauthorized

  # ==================== CROSS-POSTING ENDPOINTS ====================
  /chats/{chat_id}/messages/{message_id}/cross-post:
    parameters:
      - name: chat_id
        in: path
        required: true
        schema:
          type: string
      - name: message_id
        in: path
        required: true
        schema:
          type: string

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Cross-post message from chat to feed
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                visibility:
                  type: string
                  enum: [public, followers, private]
                  default: public
                title:
                  type: string
                  maxLength: 200
                hashtags:
                  type: array
                  items:
                    type: string
      responses:
        '201':
          description: Message cross-posted successfully
        '400':
          description: Bad Request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Not Found
        '409':
          description: Conflict (already posted)


  /chats/cross-posts:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get user's cross-posts (messages posted to feed)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
        - name: chat_id
          in: query
          required: false
          schema:
            type: string
          description: Filter by specific chat
        - name: limit
          in: query
          schema:
            type: integer
            default: 50
            maximum: 100
        - name: offset
          in: query
          schema:
            type: integer
            default: 0
      responses:
        '200':
          description: OK

  /chats/cross-posts/{cross_post_id}:
    parameters:
      - name: cross_post_id
        in: path
        required: true
        schema:
          type: string

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    delete:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Delete cross-post (remove post from feed)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: Cross-post deleted successfully

  /channels/create:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Create a new channel (alias for POST /chats with type=channel)
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                name:
                  type: string
                  description: Channel name
                description:
                  type: string
                  description: Channel description
                category:
                  type: string
                  default: general
                is_public:
                  type: boolean
                  default: true
                max_members:
                  type: integer
                  default: 10000
                tags:
                  type: array
                  items:
                    type: string
                avatar_url:
                  type: string
                settings:
                  type: object
                  properties:
                    can_members_post:
                      type: boolean
                      default: false
                    post_approval_required:
                      type: boolean
                      default: false
                    allow_comments:
                      type: boolean
                      default: true
                    welcome_message:
                      type: string
              required:
                - name
      responses:
        '201':
          description: Channel created successfully

  /channels/link/{link}:
    parameters:
      - name: link
        in: path
        required: true
        schema:
          type: string
        description: Channel link/slug

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get channel info by link (no auth required)
      parameters:
        - name: Authorization
          in: header
          required: false
          schema:
            type: string
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                type: object
                properties:
                  success:
                    type: boolean
                  data:
                    $ref: '#/components/schemas/ChannelInfo'
        '404':
          description: Channel not found

# ==================== SCHEMAS ====================
components:
  schemas:
    # User schemas
    User:
      type: object
      properties:
        id:
          type: string
          description: User ID as string
        username:
          type: string
        email:
          type: string
        avatar_url:
          type: string
          nullable: true
        first_name:
          type: string
          nullable: true
        last_name:
          type: string
          nullable: true
        phone:
          type: string
          nullable: true
        role:
          type: string
          enum: [user, admin]
        email_verified:
          type: boolean
        created_at:
          type: string
          format: date-time


    UserShort:
      type: object
      properties:
        id:
          type: string
        username:
          type: string
        avatar_url:
          type: string
          nullable: true
        first_name:
          type: string
          nullable: true
        last_name:
          type: string
          nullable: true

    # Project schemas
    ProjectType:
      type: object
      properties:
        id:
          type: string
          description: Type ID as string
        name:
          type: string
        slug:
          type: string
        icon:
          type: string
          nullable: true
        created_at:
          type: string
          format: date-time

    Category:
      type: object
      properties:
        id:
          type: string
          description: Category ID as string
        name:
          type: string
        slug:
          type: string
        description:
          type: string
          nullable: true
        color:
          type: string
          nullable: true
        created_at:
          type: string
          format: date-time

    ProjectCard:
      type: object
      properties:
        id:
          type: string
          description: Project ID as string
        title:
          type: string
        slug:
          type: string
        short_description:
          type: string
        poster_url:
          type: string
          nullable: true
        views:
          type: integer
        likes:
          type: integer
        average_rating:
          type: number
        total_ratings:
          type: integer
        type:
          type: object
          properties:
            name:
              type: string
            slug:
              type: string
        created_at:
          type: string
          format: date-time
        updated_at:
          type: string
          format: date-time

    ProjectDetail:
      type: object
      allOf:
        - $ref: '#/components/schemas/ProjectCard'
        - type: object
          properties:
            full_description:
              type: string
            cover_url:
              type: string
              nullable: true
            website_url:
              type: string
              nullable: true
            release_date:
              type: string
              format: date
              nullable: true
            platform:
              type: string
              nullable: true
            developer:
              type: string
              nullable: true
            publisher:
              type: string
              nullable: true
            duration:
              type: integer
            file_size:
              type: string
              nullable: true
            language:
              type: string
              nullable: true
            age_rating:
              type: string
              nullable: true
            price:
              type: number
              nullable: true
            is_free:
              type: boolean
            status:
              type: string
              enum: [active, draft, archived]
            categories:
              type: array
              items:
                $ref: '#/components/schemas/Category'
            media:
              type: array
              items:
                $ref: '#/components/schemas/MediaItem'
            author:
              type: object
              properties:
                id:
                  type: string
                username:
                  type: string
                email:
                  type: string

    MediaItem:
      type: object
      properties:
        id:
          type: string
        type:
          type: string
          enum: [image, video, screenshot, trailer]
        url:
          type: string
        thumbnail_url:
          type: string
          nullable: true
        title:
          type: string
          nullable: true
        description:
          type: string
          nullable: true
        sort_order:
          type: integer
        is_main:
          type: boolean

    Pagination:
      type: object
      properties:
        page:
          type: integer
        limit:
          type: integer
        total:
          type: integer
        pages:
          type: integer

    # Chat schemas
    Chat:
      type: object
      properties:
        id:
          type: string
          description: Chat ID as string
        name:
          type: string
        type:
          type: string
          enum: [private, group, channel]
        avatar_url:
          type: string
          nullable: true
        description:
          type: string
          nullable: true
        created_by:
          type: string
          description: Creator ID as string
        created_at:
          type: string
          format: date-time
        last_message_at:
          type: string
          format: date-time
          nullable: true
        user_role:
          type: string
          enum: [owner, admin, member]
          description: User's role in chat
        joined_at:
          type: string
          format: date-time
          nullable: true
        is_public:
          type: boolean
          description: Is chat public
        max_members:
          type: integer
          description: Maximum members (0 = unlimited)
        member_count:
          type: integer
          description: Current member count
        category:
          type: string
          nullable: true
          description: Category for public channels
        tags:
          type: array
          items:
            type: string
          description: Tags for searching
        participants_count:
          type: integer
          description: Number of participants
        unread_count:
          type: integer
          description: Number of unread messages
        is_member:
          type: boolean
          description: Is user member of this chat
        can_join:
          type: boolean
          description: Can user join this public chat

    ChatDetail:
      type: object
      allOf:
        - $ref: '#/components/schemas/Chat'
        - type: object
          properties:
            creator:
              $ref: '#/components/schemas/UserShort'
            participants:
              type: array
              items:
                $ref: '#/components/schemas/ChatParticipant'
            participants_count:
              type: integer
            message_count:
              type: integer
            pinned_message:
              $ref: '#/components/schemas/PinnedMessage'
              nullable: true
            other_user:
              $ref: '#/components/schemas/UserShort'
              nullable: true
              description: For private chats only
            settings:
              type: object
            is_active:
              type: boolean

    PublicChat:
      type: object
      allOf:
        - $ref: '#/components/schemas/Chat'
        - type: object
          properties:
            creator:
              $ref: '#/components/schemas/UserShort'
            can_join:
              type: boolean
              description: Can current user join this chat

    ChatParticipant:
      type: object
      properties:
        user_id:
          type: string
        username:
          type: string
        avatar_url:
          type: string
          nullable: true
        first_name:
          type: string
          nullable: true
        last_name:
          type: string
          nullable: true
        role:
          type: string
          enum: [owner, admin, member]
        joined_at:
          type: string
          format: date-time
        last_read_at:
          type: string
          format: date-time
          nullable: true

    Message:
      type: object
      properties:
        id:
          type: string
          description: Message ID as string
        chat_id:
          type: string
          description: Chat ID as string
        sender:
          $ref: '#/components/schemas/UserShort'
        content:
          type: string
        message_type:
          type: string
          enum: [text, image, video, audio, file, system]
        file_url:
          type: string
          nullable: true
        file_name:
          type: string
          nullable: true
        file_size:
          type: integer
          nullable: true
        thumbnail_url:
          type: string
          nullable: true
        image_width:
          type: integer
          nullable: true
        image_height:
          type: integer
          nullable: true
        reply_to:
          type: string
          nullable: true
          description: Reply message ID as string
        reply_message:
          $ref: '#/components/schemas/ReplyMessage'
          nullable: true
        created_at:
          type: string
          format: date-time
        is_mine:
          type: boolean
          description: Is message sent by current user
        reactions:
          type: array
          items:
            $ref: '#/components/schemas/MessageReaction'

    ReplyMessage:
      type: object
      properties:
        id:
          type: string
        sender:
          type: object
          properties:
            id:
              type: string
            username:
              type: string
        content:
          type: string
        message_type:
          type: string
        created_at:
          type: string
          format: date-time

    MessageReaction:
      type: object
      properties:
        reaction:
          type: string
        count:
          type: integer
        users:
          type: array
          items:
            type: string

    PinnedMessage:
      type: object
      properties:
        id:
          type: string
          description: Message ID as string
        content:
          type: string
        message_type:
          type: string
        sender_id:
          type: string
        created_at:
          type: string
          format: date-time
        pinned_by:
          type: object
          properties:
            id:
              type: string
            username:
              type: string
        pinned_at:
          type: string
          format: date-time
        reason:
          type: string
          nullable: true

    # Auth and API response schemas
    AuthResponse:
      type: object
      properties:
        success:
          type: boolean
        message:
          type: string
        token:
          type: string
          nullable: true
        user:
          $ref: '#/components/schemas/User'
          nullable: true

    ApiResponse:
      type: object
      properties:
        success:
          type: boolean
        message:
          type: string
          nullable: true
        data:
          type: object
          nullable: true
        error:
          type: string
          nullable: true
        statusCode:
          type: integer
          nullable: true

    # Feed schemas
    CreatePostRequest:
      type: object
      properties:
        title:
          type: string
          maxLength: 200
        content:
          type: string
          minLength: 4
          maxLength: 2000
        media_urls:
          type: array
          items:
            type: string
          maxItems: 10
        hashtags:
          type: array
          items:
            type: string
          maxItems: 10
        visibility:
          type: string
          enum: [public, followers, private]
          default: public
      required:
        - content

    ImageUploadResponse:
      type: object
      properties:
        success:
          type: boolean
        data:
          type: object
          properties:
            url:
              type: string
              description: Public URL to uploaded image
            key:
              type: string
              description: Storage key in Object Storage
            content_type:
              type: string
              description: MIME type of the image
            size_bytes:
              type: integer
              description: Size of uploaded image in bytes

    UploadURLResponse:
      type: object
      properties:
        upload_url:
          type: string
          description: Presigned URL for direct file upload
        public_url:
          type: string
          description: Public URL to access the uploaded file
        object_key:
          type: string
          description: Object key in storage
        content_type:
          type: string
          description: MIME type of the file
        expires_in:
          type: integer
          description: URL expiration time in seconds
        file_name:
          type: string
          description: Original file name

    AvatarUpdateRequest:
      type: object
      required:
        - avatar_url
      properties:
        avatar_url:
          type: string
          description: Public URL of the uploaded avatar
        file_name:
          type: string
          description: Original file name
        file_size:
          type: integer
          description: File size in bytes

    UploadURLRequest:
      type: object
      required:
        - file_name
      properties:
        file_name:
          type: string
          description: Name of the file to upload
        content_type:
          type: string
          description: MIME type of the file
          default: "image/jpeg"

    Post:
      type: object
      properties:
        id:
          type: string
        user_id:
          type: string
        title:
          type: string
        content:
          type: string
        content_preview:
          type: string
        media_urls:
          type: array
          items:
            type: string
        likes_count:
          type: integer
        comments_count:
          type: integer
        reposts_count:
          type: integer
        views_count:
          type: integer
        bookmarks_count:
          type: integer
        is_repost:
          type: boolean
        original_post_id:
          type: string
          nullable: true
        visibility:
          type: string
        created_at:
          type: string
          format: date-time
        updated_at:
          type: string
          format: date-time
        time_ago:
          type: string
        hashtags:
          type: array
          items:
            type: string
        author:
          $ref: '#/components/schemas/User'
        interactions:
          $ref: '#/components/schemas/PostInteractions'

    PostInteractions:
      type: object
      properties:
        is_liked:
          type: boolean
        is_bookmarked:
          type: boolean
        is_following:
          type: boolean
        is_owner:
          type: boolean

    LikeResponse:
      type: object
      properties:
        post_id:
          type: string
        liked:
          type: boolean
        likes_count:
          type: integer
        user_id:
          type: string
        action:
          type: string

    CommentLikeResponse:
      type: object
      properties:
        comment_id:
          type: string
        liked:
          type: boolean
        likes_count:
          type: integer
        user_id:
          type: string
        action:
          type: string

    Hashtag:
      type: object
      properties:
        id:
          type: string
        name:
          type: string
        normalized_name:
          type: string
        posts_count:
          type: integer
        trend_score:
          type: number
        last_used_at:
          type: string
          format: date-time
        created_at:
          type: string
          format: date-time

    BookmarkDetail:
      type: object
      properties:
        id:
          type: string
        user_id:
          type: string
        post_id:
          type: string
        folder:
          type: string
        notes:
          type: string
          nullable: true
        created_at:
          type: string
          format: date-time
        post:
          $ref: '#/components/schemas/Post'

    SearchResults:
      type: object
      properties:
        posts:
          type: array
          items:
            $ref: '#/components/schemas/Post'
        users:
          type: array
          items:
            $ref: '#/components/schemas/UserShort'
        hashtags:
          type: array
          items:
            $ref: '#/components/schemas/Hashtag'
        total:
          type: integer

    Notification:
      type: object
      properties:
        id:
          type: string
        type:
          type: string
          enum: [like, comment, comment_reply, repost, follow]
        entity_type:
          type: string
        entity_id:
          type: string
        from_user:
          $ref: '#/components/schemas/UserShort'
        message:
          type: string
        is_read:
          type: boolean
        created_at:
          type: string
          format: date-time
        time_ago:
          type: string
        extra_data:
          type: object
          nullable: true
          properties:
            action:
              type: string

    Repost:
      type: object
      properties:
        id:
          type: string
        original_post_id:
          type: string
        user_id:
          type: string
        comment:
          type: string
          nullable: true
        created_at:
          type: string
          format: date-time

    Comment:
      type: object
      properties:
        id:
          type: string
        post_id:
          type: string
        user_id:
          type: string
        parent_comment_id:
          type: string
          nullable: true
        content:
          type: string
        likes_count:
          type: integer
        replies_count:
          type: integer
        is_edited:
          type: boolean
        created_at:
          type: string
          format: date-time
        updated_at:
          type: string
          format: date-time
        time_ago:
          type: string
        author:
          $ref: '#/components/schemas/User'
        interactions:
          type: object
          properties:
            is_liked:
              type: boolean
            is_owner:
              type: boolean
        replies:
          type: array
          items:
            $ref: '#/components/schemas/Comment'
          nullable: true
        has_more_replies:
          type: boolean
          nullable: true

    CommentsResponse:
      type: object
      properties:
        comments:
          type: array
          items:
            $ref: '#/components/schemas/Comment'
        pagination:
          type: object
          properties:
            limit:
              type: integer
            offset:
              type: integer
            total:
              type: integer
            has_more:
              type: boolean

    FollowResponse:
      type: object
      properties:
        following:
          type: boolean
        target_user_id:
          type: string
        current_user_id:
          type: string
        counters:
          type: object
          properties:
            target_followers:
              type: integer
            current_following:
              type: integer

    FollowersResponse:
      type: object
      properties:
        users:
          type: array
          items:
            type: object
            properties:
              id:
                type: string
              username:
                type: string
              avatar_url:
                type: string
                nullable: true
              first_name:
                type: string
                nullable: true
              last_name:
                type: string
                nullable: true
              full_name:
                type: string
              bio:
                type: string
                nullable: true
              is_following:
                type: boolean
              is_owner:
                type: boolean
              followed_at:
                type: string
                format: date-time
              time_ago:
                type: string
        mode:
          type: string
          enum: [followers, following]
        target_user_id:
          type: string
        counters:
          type: object
          properties:
            followers:
              type: integer
            following:
              type: integer
        pagination:
          type: object
          properties:
            limit:
              type: integer
            offset:
              type: integer
            total:
              type: integer
            has_more:
              type: boolean

    BookmarkResponse:
      type: object
      properties:
        post_id:
          type: string
        bookmarked:
          type: boolean
        bookmarks_count:
          type: integer

    ProfileResponse:
      type: object
      properties:
        profile:
          type: object
          properties:
            id:
              type: string
            username:
              type: string
            email:
              type: string
              nullable: true
            first_name:
              type: string
            last_name:
              type: string
            full_name:
              type: string
            avatar_url:
              type: string
            bio:
              type: string
            role:
              type: string
            status:
              type: string
            followers_count:
              type: integer
            following_count:
              type: integer
            posts_count:
              type: integer
            created_at:
              type: string
              format: date-time
            updated_at:
              type: string
              format: date-time
            time_ago:
              type: string
            is_following:
              type: boolean
            is_owner:
              type: boolean
            recent_posts:
              type: array
              items:
                $ref: '#/components/schemas/Post'

    TrendingResponse:
      type: object
      properties:
        trending_hashtags:
          type: array
          items:
            type: object
            properties:
              id:
                type: string
              name:
                type: string
              posts_count:
                type: integer
              trend_score:
                type: number
              last_used:
                type: string
                format: date-time
              time_ago:
                type: string
        trending_posts:
          type: array
          items:
            $ref: '#/components/schemas/Post'
        trending_users:
          type: array
          items:
            type: object
            properties:
              id:
                type: string
              username:
                type: string
              avatar_url:
                type: string
              followers_count:
                type: integer
              posts_count:
                type: integer
              created_at:
                type: string
                format: date-time
              time_ago:
                type: string
        period:
          type: string
        limit:
          type: integer

    # New chat-specific schemas
    ChatCreateRequest:
      type: object
      properties:
        type:
          type: string
          enum: [private, group, channel]
          description: Type of chat
        name:
          type: string
          maxLength: 255
          description: Chat name (for group/channel)
        description:
          type: string
          maxLength: 1000
          description: Chat description
        other_user_id:
          type: string
          description: Required for private chats
        avatar_url:
          type: string
          description: URL to chat avatar
        is_public:
          type: boolean
          default: false
          description: Is chat public (for group/channel)
        max_members:
          type: integer
          default: 100
          description: Maximum members (0 = unlimited)
        category:
          type: string
          default: general
          description: Category for public channels
        tags:
          type: array
          items:
            type: string
          maxItems: 10
          description: Tags for searching
        participants:
          type: array
          items:
            type: string
          maxItems: 50
          description: Initial participants for private groups
      required:
        - type

    MessageSendRequest:
      type: object
      properties:
        content:
          type: string
          minLength: 1
          maxLength: 5000
          description: Message text
        message_type:
          type: string
          enum: [text, image, video, audio, file]
          default: text
          description: Type of message
        file_url:
          type: string
          maxLength: 500
          description: URL to file (for image/file messages)
        file_name:
          type: string
          maxLength: 255
          description: Original file name
        file_size:
          type: integer
          description: File size in bytes
        file_mime_type:
          type: string
          maxLength: 100
          description: MIME type of file
        thumbnail_url:
          type: string
          maxLength: 500
          description: Thumbnail URL for images/videos
        image_width:
          type: integer
          description: Image width in pixels
        image_height:
          type: integer
          description: Image height in pixels
        reply_to:
          type: string
          description: ID of message to reply to
      required:
        - content

    MessagesResponse:
      type: object
      properties:
        messages:
          type: array
          items:
            $ref: '#/components/schemas/Message'
        total:
          type: integer
        limit:
          type: integer
        offset:
          type: integer
        has_more:
          type: boolean
        next_cursor:
          type: string
          format: date-time

    FeedResponse:
      type: object
      properties:
        posts:
          type: array
          items:
            $ref: '#/components/schemas/Post'
        pagination:
          type: object
          properties:
            limit:
              type: integer
            offset:
              type: integer
            total:
              type: integer
            has_more:
              type: boolean
        category:
          type: string
        user_id:
          type: string

    # Chat-specific schemas that need to be defined
    Participant:
      type: object
      properties:
        user_id:
          type: string
        username:
          type: string
        avatar_url:
          type: string
        first_name:
          type: string
        last_name:
          type: string
        role:
          type: string

    BannedUser:
      type: object
      properties:
        user_id:
          type: string
        username:
          type: string
        banned_by:
          type: string
        reason:
          type: string
        expires_at:
          type: string

    File:
      type: object
      properties:
        id:
          type: string
        file_name:
          type: string
        file_type:
          type: string
        file_url:
          type: string
        file_size:
          type: integer
        uploaded_by:
          type: string

    FileDetail:
      type: object
      properties:
        id:
          type: string
        file_name:
          type: string
        file_type:
          type: string
        file_url:
          type: string
        file_size:
          type: integer
        uploaded_by:
          type: string
        created_at:
          type: string

    Bookmark:
      type: object
      properties:
        id:
          type: string
        message_id:
          type: string
        chat_id:
          type: string
        title:
          type: string
        created_at:
          type: string

    UserSearchResult:
      type: object
      properties:
        id:
          type: string
        username:
          type: string
        avatar_url:
          type: string

    SearchResult:
      type: object
      properties:
        type:
          type: string
        id:
          type: string
        content:
          type: string

    UserStats:
      type: object
      properties:
        total_messages:
          type: integer
        total_chats:
          type: integer
        total_files:
          type: integer

    ChatStats:
      type: object
      properties:
        total_messages:
          type: integer
        total_participants:
          type: integer
        total_files:
          type: integer

    OnlineUser:
      type: object
      properties:
        user_id:
          type: string
        username:
          type: string
        last_seen:
          type: string

    # New channel-specific schemas
    PopularChat:
      type: object
      properties:
        id:
          type: string
        name:
          type: string
        description:
          type: string
        type:
          type: string
        member_count:
          type: integer
        category:
          type: string
        is_public:
          type: boolean
        popularity_score:
          type: number

    ChannelInfo:
      type: object
      properties:
        id:
          type: string
        name:
          type: string
        description:
          type: string
        link:
          type: string
        type:
          type: string
        category:
          type: string
        is_public:
          type: boolean
        member_count:
          type: integer
        max_members:
          type: integer
        created_at:
          type: string
          format: date-time
        creator:
          $ref: '#/components/schemas/UserShort'
        settings:
          type: object
        is_member:
          type: boolean

    Subscriber:
      type: object
      properties:
        user_id:
          type: string
        username:
          type: string
        avatar_url:
          type: string
        joined_at:
          type: string
          format: date-time

    ChannelSearchResult:
      type: object
      properties:
        id:
          type: string
        name:
          type: string
        description:
          type: string
        link:
          type: string
        type:
          type: string
        member_count:
          type: integer
        category:
          type: string

    FeaturedChannel:
      type: object
      properties:
        id:
          type: string
        name:
          type: string
        description:
          type: string
        link:
          type: string
        type:
          type: string
        member_count:
          type: integer
        category:
          type: string
        is_verified:
          type: boolean
        is_featured:
          type: boolean
        featured_order:
          type: integer

  securitySchemes:
    jwtAuth:
      type: http
      scheme: bearer
      bearerFormat: JWT
      description: JWT токен для аутентификации
  # ==================== НОВЫЕ ЭНДПОИНТЫ ====================

  /chats/private:
    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Create or get private chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              properties:
                other_user_id:
                  type: string
                  description: ID of the other user for private chat
              required:
                - other_user_id
      responses:
        '200':
          description: Chat already exists
        '201':
          description: Chat created successfully
        '400':
          description: Bad request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: User not found

  /chats/{chatId}/partner:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get partner info for private chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: Partner information retrieved
        '400':
          description: Not a private chat
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Chat not found

  /chats/{chatId}/typing:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get typing status of chat participants
      parameters:
        - name: Authorization
          in: header
          required: false
          schema:
            type: string
      responses:
        '200':
          description: Typing status retrieved
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Chat not found

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Update user's typing status
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      requestBody:
        required: false
        content:
          application/json:
            schema:
              type: object
              properties:
                is_typing:
                  type: boolean
                  default: true
      responses:
        '200':
          description: Typing status updated
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Chat not found

  /chats/{chatId}/read:
    parameters:
      - name: chatId
        in: path
        required: true
        schema:
          type: string

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    post:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Mark all messages as read in chat
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: Messages marked as read
        '400':
          description: Bad request
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Chat not found

  /messages/{messageId}/status:
    parameters:
      - name: messageId
        in: path
        required: true
        schema:
          type: string

    options:
      x-yc-apigateway-integration:
        type: dummy
        content:
          '*': 'CORS'
        http_code: 200
        http_headers:
          Access-Control-Allow-Origin: '*'
          Access-Control-Allow-Methods: 'GET,POST,PUT,DELETE,OPTIONS,PATCH'
          Access-Control-Allow-Headers: 'Content-Type,Authorization,X-Requested-With,Accept'
          Access-Control-Allow-Credentials: 'true'
          Access-Control-Max-Age: '86400'
      responses:
        '200':
          description: CORS preflight response

    get:
      x-yc-apigateway-integration:
        type: cloud_functions
        function_id: d4e0csp62k4o2hnkhqd5
        service_account_id: ajefmqoui2aero7phlq6
        payload_format_version: "1.0"
      summary: Get message delivery and read status
      parameters:
        - name: Authorization
          in: header
          required: true
          schema:
            type: string
      responses:
        '200':
          description: Message status retrieved
        '401':
          description: Unauthorized
        '403':
          description: Forbidden
        '404':
          description: Message not found

# Здесь должны быть остальные ваши существующие пути
# и секция components со схемами
MANUAL

    echo "📋 Создал шаблон. Теперь вам нужно:"
    echo "1. Откройте файл manual_merge.yaml"
    echo "2. Скопируйте ВСЕ ваши существующие пути из вашего OpenAPI файла"
    echo "3. Вставьте их после 'paths:' но ПЕРЕД новыми путями"
    echo "4. Скопируйте секцию 'components:' из вашего файла"
    echo "5. Обновите API Gateway:"
    echo "   yc serverless api-gateway update $GATEWAY_ID --spec=manual_merge.yaml"
    exit 1
fi

echo "✅ Пути объединены"

echo "🔄 Обновляю версию API..."
jq '.info.version = "3.1.1"' merged_openapi.json > final_openapi.json

echo "✅ Создана финальная спецификация"

# Конвертируем JSON обратно в YAML для удобства чтения
python3 -c "
import json, yaml
with open('final_openapi.json') as f:
    data = json.load(f)
with open('final_openapi.yaml', 'w') as f:
    yaml.dump(data, f, default_flow_style=False, allow_unicode=True)
" 2>/dev/null || echo "⚠️ Не удалось конвертировать в YAML, использую JSON"

echo "🔄 Обновляю API Gateway..."
if [ -f "final_openapi.yaml" ]; then
    yc serverless api-gateway update $GATEWAY_ID --spec=final_openapi.yaml
else
    yc serverless api-gateway update $GATEWAY_ID --spec=final_openapi.json
fi

if [ $? -eq 0 ]; then
    echo ""
    echo "🎉 УСПЕХ! Новые эндпоинты добавлены к существующей спецификации!"
    echo ""
    echo "📋 ДОБАВЛЕННЫЕ ЭНДПОИНТЫ:"
    echo "1. POST   /chats/private"
    echo "2. GET    /chats/{chatId}/partner"
    echo "3. GET    /chats/{chatId}/typing"
    echo "4. POST   /chats/{chatId}/typing"
    echo "5. POST   /chats/{chatId}/read"
    echo "6. GET    /messages/{id}/status"
    echo ""
    echo "✅ Все существующие эндпоинты сохранены"
    echo "📅 Версия API обновлена до 3.1.1"
else
    echo "❌ Ошибка при обновлении"
    echo ""
    echo "💡 РУЧНОЙ СПОСОБ:"
    echo "1. Скопируйте ваш оригинальный OpenAPI файл"
    echo "2. Добавьте новые пути в раздел 'paths:' (можно в начало)"
    echo "3. Обновите версию в 'info.version' на '3.1.1'"
    echo "4. Выполните команду:"
    echo "   yc serverless api-gateway update $GATEWAY_ID --spec=ваш_файл.yaml"
fi

# Очистка
rm -f current_gateway.json current_openapi.json new_paths.json merged_openapi.json final_openapi.json final_openapi.yaml 2>/dev/null
EOF

chmod +x add_to_existing.sh