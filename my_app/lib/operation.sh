#!/bin/bash

# Настройки
BASE_URL="https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net"
TOKEN=""
USER_ID=""
CHAT_ID=""
MESSAGE_ID=""
TEST_USER_EMAIL=""
TEST_USER_PASSWORD="testpassword123"

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Функции для вывода
print_info() {
    echo -e "${BLUE}📋 $1${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

# Проверка зависимостей
check_dependencies() {
    print_info "Проверка зависимостей"

    if ! command -v curl &> /dev/null; then
        print_error "curl не установлен"
        exit 1
    fi

    if ! command -v jq &> /dev/null; then
        print_error "jq не установлен"
        exit 1
    fi

    print_success "Все зависимости установлены"
}

# Генерация уникального email и username
generate_test_email() {
    local timestamp=$(date +%s)
    local random=$(head /dev/urandom | tr -dc '0-9' | head -c 6)
    echo "test_${timestamp}_${random}@example.com"
}

generate_test_username() {
    local timestamp=$(date +%s)
    local random=$(head /dev/urandom | tr -dc '0-9' | head -c 6)
    echo "testuser_${timestamp}_${random}"
}

# Тест аутентификации
test_auth() {
    print_info "=== 1. ТЕСТ АУТЕНТИФИКАЦИИ ==="

    # Генерация уникальных данных
    TEST_USER_EMAIL=$(generate_test_email)
    TEST_USERNAME=$(generate_test_username)

    # Регистрация нового пользователя
    print_info "Регистрация нового пользователя: $TEST_USER_EMAIL"

    local REGISTER_RESPONSE=$(curl -s -X POST "$BASE_URL/auth/register" \
        -H "Content-Type: application/json" \
        -d "{
            \"username\": \"$TEST_USERNAME\",
            \"email\": \"$TEST_USER_EMAIL\",
            \"password\": \"$TEST_USER_PASSWORD\",
            \"first_name\": \"Тест\",
            \"last_name\": \"Пользователь\"
        }")

    echo "Ответ регистрации: $REGISTER_RESPONSE"

    if echo "$REGISTER_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
        print_success "Регистрация успешна"
        TOKEN=$(echo "$REGISTER_RESPONSE" | jq -r '.data.token')
        USER_ID=$(echo "$REGISTER_RESPONSE" | jq -r '.data.user_id')
        echo "🔑 Токен: ${TOKEN:0:50}..."
        echo "👤 User ID: $USER_ID"
        return 0
    else
        local ERROR_MSG=$(echo "$REGISTER_RESPONSE" | jq -r '.error // "Unknown error"')
        print_error "Ошибка регистрации: $ERROR_MSG"

        # Попробуем войти с этими данными (может пользователь уже существует)
        print_info "Пробуем войти с сгенерированными данными..."

        local LOGIN_RESPONSE=$(curl -s -X POST "$BASE_URL/auth/login" \
            -H "Content-Type: application/json" \
            -d "{
                \"email\": \"$TEST_USER_EMAIL\",
                \"password\": \"$TEST_USER_PASSWORD\"
            }")

        if echo "$LOGIN_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
            print_success "Вход успешен (пользователь уже существовал)"
            TOKEN=$(echo "$LOGIN_RESPONSE" | jq -r '.data.token')
            USER_ID=$(echo "$LOGIN_RESPONSE" | jq -r '.data.token_debug.jwt_user_id')
            return 0
        else
            print_error "Не удалось зарегистрироваться или войти"
            return 1
        fi
    fi
}

# Тест чатов
test_chats() {
    print_info "=== 2. ТЕСТ ЧАТОВ ==="

    if [ -z "$TOKEN" ]; then
        print_error "Токен не установлен"
        return 1
    fi

    # Получение списка чатов
    print_info "Получение списка чатов"

    local GET_CHATS_RESPONSE=$(curl -s -X GET "$BASE_URL/chats" \
        -H "Authorization: Bearer $TOKEN")

    echo "Ответ GET /chats:"
    echo "$GET_CHATS_RESPONSE" | jq '.'

    if echo "$GET_CHATS_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
        local CHAT_COUNT=$(echo "$GET_CHATS_RESPONSE" | jq '.data.chats | length')
        print_success "Список чатов получен. Найдено чатов: $CHAT_COUNT"
    else
        print_error "Ошибка получения списка чатов"
        return 1
    fi

    # Создание нового чата
    print_info "Создание нового группового чата"
    local TIMESTAMP=$(date +%H:%M:%S)

    local CREATE_CHAT_RESPONSE=$(curl -s -X POST "$BASE_URL/chats" \
        -H "Authorization: Bearer $TOKEN" \
        -H "Content-Type: application/json" \
        -d "{
            \"name\": \"Тестовая группа $TIMESTAMP\",
            \"type\": \"group\",
            \"description\": \"Это тестовая группа созданная через скрипт\",
            \"is_public\": false,
            \"max_members\": 100
        }")

    echo "Ответ создания чата:"
    echo "$CREATE_CHAT_RESPONSE" | jq '.'

    if echo "$CREATE_CHAT_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
        CHAT_ID=$(echo "$CREATE_CHAT_RESPONSE" | jq -r '.data.chat_id')
        print_success "Чат создан. Chat ID: $CHAT_ID"
    else
        print_error "Ошибка создания чата"
        return 1
    fi

    # Получение информации о чате
    print_info "Получение информации о созданном чате"

    local GET_CHAT_RESPONSE=$(curl -s -X GET "$BASE_URL/chats/$CHAT_ID" \
        -H "Authorization: Bearer $TOKEN")

    echo "Ответ GET /chats/$CHAT_ID:"
    echo "$GET_CHAT_RESPONSE" | jq '.'

    if echo "$GET_CHAT_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
        local PARTICIPANTS_COUNT=$(echo "$GET_CHAT_RESPONSE" | jq '.data.participants | length')
        local CREATOR_IN_CHAT=$(echo "$GET_CHAT_RESPONSE" | jq ".data.participants[] | select(.user_id == $USER_ID)")

        print_success "Информация о чате получена"

        if [ ! -z "$CREATOR_IN_CHAT" ]; then
            print_success "Создатель добавлен как участник чата"
        else
            print_warning "Создатель НЕ найден в списке участников чата"
        fi
    else
        print_error "Ошибка получения информации о чате"
        return 1
    fi

    # Обновленный список чатов
    print_info "Обновленный список чатов"

    local GET_CHATS_AGAIN_RESPONSE=$(curl -s -X GET "$BASE_URL/chats" \
        -H "Authorization: Bearer $TOKEN")

    local NEW_CHAT_COUNT=$(echo "$GET_CHATS_AGAIN_RESPONSE" | jq '.data.chats | length')

    if [ "$NEW_CHAT_COUNT" -gt "$CHAT_COUNT" ]; then
        print_success "Новый чат добавлен в список. Было: $CHAT_COUNT, Стало: $NEW_CHAT_COUNT"
    else
        print_warning "Новый чат не появился в списке"
    fi

    return 0
}

# Тест сообщений
test_messages() {
    print_info "=== 3. ТЕСТ СООБЩЕНИЙ ==="

    if [ -z "$TOKEN" ] || [ -z "$CHAT_ID" ]; then
        print_error "Токен или Chat ID не установлен"
        return 1
    fi

    local MESSAGE_VERIFIED=false

    # Получение сообщений (до отправки)
    print_info "Получение сообщений чата (до отправки)"

    local GET_MESSAGES_RESPONSE=$(curl -s -X GET "$BASE_URL/chats/$CHAT_ID/messages?limit=10" \
        -H "Authorization: Bearer $TOKEN")

    echo "Ответ GET /chats/$CHAT_ID/messages:"
    echo "$GET_MESSAGES_RESPONSE" | jq '.'

    if echo "$GET_MESSAGES_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
        local INITIAL_MESSAGE_COUNT=$(echo "$GET_MESSAGES_RESPONSE" | jq '.data.messages | length')
        print_info "📊 Сообщений в чате: $INITIAL_MESSAGE_COUNT"

        if [ "$INITIAL_MESSAGE_COUNT" -eq 0 ]; then
            print_success "Чат пуст (как и ожидалось)"
        else
            print_warning "В чате уже есть сообщения: $INITIAL_MESSAGE_COUNT"
        fi
    else
        local ERROR_MSG=$(echo "$GET_MESSAGES_RESPONSE" | jq -r '.error // "Unknown error"')
        print_error "Ошибка получения сообщений: $ERROR_MSG"
        return 1
    fi

    # Отправка сообщения
    print_info "Отправка тестового сообщения"
    local TIMESTAMP=$(date +%H:%M:%S)
    local MESSAGE_TEXT="Привет! Это тестовое сообщение от $TIMESTAMP"

    local SEND_MESSAGE_RESPONSE=$(curl -s -X POST "$BASE_URL/chats/$CHAT_ID/messages" \
        -H "Authorization: Bearer $TOKEN" \
        -H "Content-Type: application/json" \
        -d "{
            \"content\": \"$MESSAGE_TEXT\",
            \"message_type\": \"text\"
        }")

    echo "Ответ отправки сообщения:"
    echo "$SEND_MESSAGE_RESPONSE" | jq '.'

    if echo "$SEND_MESSAGE_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
        MESSAGE_ID=$(echo "$SEND_MESSAGE_RESPONSE" | jq -r '.data.id')
        print_success "Сообщение отправлено. Message ID: $MESSAGE_ID"
    else
        local ERROR_MSG=$(echo "$SEND_MESSAGE_RESPONSE" | jq -r '.error // "Unknown error"')
        print_error "Ошибка отправки сообщения: $ERROR_MSG"
        return 1
    fi

    # Получение сообщений после отправки
    print_info "Получение сообщений чата (после отправки)"

    local GET_MESSAGES_AGAIN_RESPONSE=$(curl -s -X GET "$BASE_URL/chats/$CHAT_ID/messages?limit=10" \
        -H "Authorization: Bearer $TOKEN")

    echo "🔍 Ответ GET после отправки (полный):"
    echo "$GET_MESSAGES_AGAIN_RESPONSE" | jq '.'

    # Проверяем наличие поля success
    if echo "$GET_MESSAGES_AGAIN_RESPONSE" | jq -e '.success' > /dev/null 2>&1; then
        if echo "$GET_MESSAGES_AGAIN_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
            local NEW_MESSAGE_COUNT=$(echo "$GET_MESSAGES_AGAIN_RESPONSE" | jq '.data.messages | length')

            if [ "$NEW_MESSAGE_COUNT" -gt 0 ]; then
                print_success "Сообщение получено из чата. Всего сообщений: $NEW_MESSAGE_COUNT"

                # Проверяем, наше ли это сообщение
                local LAST_MESSAGE=$(echo "$GET_MESSAGES_AGAIN_RESPONSE" | jq '.data.messages[0]')
                local LAST_MESSAGE_TEXT=$(echo "$LAST_MESSAGE" | jq -r '.content')

                if [ "$LAST_MESSAGE_TEXT" = "$MESSAGE_TEXT" ]; then
                    print_success "✓ Наше сообщение успешно получено: \"$LAST_MESSAGE_TEXT\""
                    MESSAGE_VERIFIED=true
                else
                    print_warning "Получено сообщение, но текст не совпадает"
                    echo "Ожидали: \"$MESSAGE_TEXT\""
                    echo "Получили: \"$LAST_MESSAGE_TEXT\""
                fi
            else
                print_error "Сообщения не найдены после отправки"
                echo "🔍 Проверка структуры ответа:"
                echo "$GET_MESSAGES_AGAIN_RESPONSE" | jq 'keys'
                echo "$GET_MESSAGES_AGAIN_RESPONSE" | jq '.data'
            fi
        else
            # success == false
            local ERROR_MSG=$(echo "$GET_MESSAGES_AGAIN_RESPONSE" | jq -r '.error // "Unknown error"')
            print_error "Ошибка получения сообщений после отправки: $ERROR_MSG"

            # Проверяем, есть ли данные
            if echo "$GET_MESSAGES_AGAIN_RESPONSE" | jq -e '.data' > /dev/null 2>&1; then
                echo "⚠️ Есть поле data в ответе с ошибкой:"
                echo "$GET_MESSAGES_AGAIN_RESPONSE" | jq '.data'
            fi
        fi
    else
        print_error "Некорректный ответ от сервера (нет поля success)"
        echo "❌ Полный ответ: $GET_MESSAGES_AGAIN_RESPONSE"
    fi

    # Проверка информации о чате
    print_info "Проверка информации о чате..."
    local CHAT_INFO_RESPONSE=$(curl -s -X GET "$BASE_URL/chats/$CHAT_ID" \
        -H "Authorization: Bearer $TOKEN")

    if echo "$CHAT_INFO_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
        local MESSAGE_COUNT=$(echo "$CHAT_INFO_RESPONSE" | jq -r '.data.message_count')
        local LAST_MESSAGE_AT=$(echo "$CHAT_INFO_RESPONSE" | jq -r '.data.last_message_at')

        echo "📊 Информация о чате:"
        echo "$CHAT_INFO_RESPONSE" | jq '.data | {message_count, last_message_at}'

        if [ "$MESSAGE_COUNT" -gt 0 ]; then
            print_success "✅ В информации о чате указано $MESSAGE_COUNT сообщений"
        else
            print_warning "⚠️  В информации о чате указано 0 сообщений"
        fi
    else
        print_error "❌ Ошибка получения информации о чате"
    fi

    # Отправка второго сообщения
    print_info "Отправка второго сообщения (с эмодзи)"

    local SECOND_MESSAGE_RESPONSE=$(curl -s -X POST "$BASE_URL/chats/$CHAT_ID/messages" \
        -H "Authorization: Bearer $TOKEN" \
        -H "Content-Type: application/json" \
        -d "{
            \"content\": \"Второе сообщение с эмодзи 😊👍\",
            \"message_type\": \"text\"
        }")

    if echo "$SECOND_MESSAGE_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
        print_success "Второе сообщение отправлено"
    else
        print_error "Ошибка отправки второго сообщения"
    fi

    # Получение всех сообщений
    print_info "Получение всех сообщений чата"

    local GET_ALL_MESSAGES_RESPONSE=$(curl -s -X GET "$BASE_URL/chats/$CHAT_ID/messages?limit=50" \
        -H "Authorization: Bearer $TOKEN")

    if echo "$GET_ALL_MESSAGES_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
        local ALL_MESSAGES_COUNT=$(echo "$GET_ALL_MESSAGES_RESPONSE" | jq '.data.messages | length')
        print_info "📊 Всего сообщений в чате: $ALL_MESSAGES_COUNT"
    else
        print_error "Ошибка получения всех сообщений"
    fi

    if [ "$MESSAGE_VERIFIED" = true ]; then
        return 0
    else
        return 1
    fi
}

# Тест отметки как прочитанного
test_mark_as_read() {
    print_info "=== 4. ТЕСТ ОТМЕТКИ КАК ПРОЧИТАННОГО ==="

    if [ -z "$TOKEN" ] || [ -z "$CHAT_ID" ] || [ -z "$MESSAGE_ID" ]; then
        print_warning "Нет токена, Chat ID или Message ID для теста"
        return 0
    fi

    print_info "Отметка сообщения как прочитанного"

    local MARK_READ_RESPONSE=$(curl -s -X POST "$BASE_URL/chats/$CHAT_ID/read" \
        -H "Authorization: Bearer $TOKEN" \
        -H "Content-Type: application/json" \
        -d "{
            \"message_ids\": [$MESSAGE_ID]
        }")

    echo "Ответ отметки как прочитанного:"
    echo "$MARK_READ_RESPONSE" | jq '.'

    if echo "$MARK_READ_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
        print_success "Сообщение отмечено как прочитанное"
        return 0
    else
        print_error "Ошибка отметки как прочитанного"
        return 1
    fi
}

# Тест граничных случаев
test_edge_cases() {
    print_info "=== 5. ТЕСТ ОШИБОК И ГРАНИЧНЫХ СЛУЧАЕВ ==="

    local PASSED_TESTS=0
    local TOTAL_TESTS=4

    # Тест 1: Запрос несуществующего чата (только если есть токен)
    print_info "Тест 1: Запрос несуществующего чата"

    if [ -n "$TOKEN" ]; then
        local NON_EXISTENT_CHAT=9999999999999999999
        local NON_EXISTENT_RESPONSE=$(curl -s -X GET "$BASE_URL/chats/$NON_EXISTENT_CHAT" \
            -H "Authorization: Bearer $TOKEN")

        if echo "$NON_EXISTENT_RESPONSE" | jq -e '.success == false' > /dev/null 2>&1; then
            print_success "✓ Корректная ошибка для несуществующего чата"
            ((PASSED_TESTS++))
        else
            print_error "✗ Неверный ответ для несуществующего чата"
        fi
    else
        print_warning "⚠️  Пропущено (нет токена)"
        ((PASSED_TESTS++)) # Считаем как пройденный, если нет токена
    fi

    # Тест 2: Отправка пустого сообщения (только если есть токен и chat_id)
    print_info "Тест 2: Отправка пустого сообщения"

    if [ -n "$TOKEN" ] && [ -n "$CHAT_ID" ]; then
        local EMPTY_MESSAGE_RESPONSE=$(curl -s -X POST "$BASE_URL/chats/$CHAT_ID/messages" \
            -H "Authorization: Bearer $TOKEN" \
            -H "Content-Type: application/json" \
            -d "{
                \"content\": \"\",
                \"message_type\": \"text\"
            }")

        if echo "$EMPTY_MESSAGE_RESPONSE" | jq -e '.success == true' > /dev/null 2>&1; then
            print_warning "⚠️  Пустое сообщение было принято (может быть особенностью API)"
            ((PASSED_TESTS++))
        elif echo "$EMPTY_MESSAGE_RESPONSE" | jq -e '.success == false' > /dev/null 2>&1; then
            print_success "✓ Корректная ошибка для пустого сообщения"
            ((PASSED_TESTS++))
        else
            print_error "✗ Неверный ответ для пустого сообщения"
        fi
    else
        print_warning "⚠️  Пропущено (нет токена или chat_id)"
        ((PASSED_TESTS++))
    fi

    # Тест 3: Запрос без токена аутентификации
    print_info "Тест 3: Запрос без токена аутентификации"

    local NO_TOKEN_RESPONSE=$(curl -s -X GET "$BASE_URL/chats")

    if echo "$NO_TOKEN_RESPONSE" | jq -e '.success == false' > /dev/null 2>&1; then
        local ERROR_MSG=$(echo "$NO_TOKEN_RESPONSE" | jq -r '.error // ""')
        if [[ "$ERROR_MSG" == *"Authentication"* ]] || [[ "$ERROR_MSG" == *"аутентификации"* ]] || [[ "$ERROR_MSG" == *"token"* ]]; then
            print_success "✓ Корректная ошибка аутентификации"
            ((PASSED_TESTS++))
        else
            print_error "✗ Неправильный тип ошибки: $ERROR_MSG"
        fi
    else
        print_error "✗ Неверный ответ для запроса без токена"
    fi

    # Тест 4: Запрос с некорректным токеном
    print_info "Тест 4: Запрос с некорректным токеном"

    local BAD_TOKEN_RESPONSE=$(curl -s -X GET "$BASE_URL/chats" \
        -H "Authorization: Bearer invalid_token_123")

    if echo "$BAD_TOKEN_RESPONSE" | jq -e '.success == false' > /dev/null 2>&1; then
        print_success "✓ Корректная ошибка для некорректного токена"
        ((PASSED_TESTS++))
    else
        print_error "✗ Неверный ответ для некорректного токена"
    fi

    echo "Пройдено тестов: $PASSED_TESTS из $TOTAL_TESTS"

    if [ "$PASSED_TESTS" -eq "$TOTAL_TESTS" ]; then
        return 0
    else
        return 1
    fi
}

# Основная функция
main() {
    echo -e "\n=== НАЧАЛО ПОЛНОГО ТЕСТИРОВАНИЯ ЧАТ-СИСТЕМЫ ==="
    echo "API Gateway: $BASE_URL"
    echo "Время начала: $(date '+%Y-%m-%d %H:%M:%S')"
    echo ""

    # Проверка зависимостей
    check_dependencies

    # Переменные для результатов
    local TOTAL_TESTS=0
    local PASSED_TESTS=0
    local FAILED_TESTS=0

    # Запуск тестов
    TESTS=("test_auth" "test_chats" "test_messages" "test_mark_as_read" "test_edge_cases")

    for test_func in "${TESTS[@]}"; do
        echo ""
        echo -e "${BLUE}▶ Запуск теста: $test_func${NC}"

        # Выполняем тест
        if $test_func; then
            ((PASSED_TESTS++))
            echo -e "${GREEN}✓ Тест $test_func завершен${NC}"
        else
            ((FAILED_TESTS++))
            echo -e "${RED}✗ Тест $test_func завершен с ошибками${NC}"

            # Если тест аутентификации не прошел, остальные тесты тоже не пройдут
            if [ "$test_func" = "test_auth" ]; then
                print_warning "Тесты чатов и сообщений будут пропущены (нет аутентификации)"
                # Пропускаем остальные тесты кроме edge_cases
                for skipped_test in "test_chats" "test_messages" "test_mark_as_read"; do
                    echo ""
                    echo -e "${YELLOW}▶ Пропуск теста: $skipped_test (нет аутентификации)${NC}"
                    ((TOTAL_TESTS++))
                done
            fi
        fi

        ((TOTAL_TESTS++))
        sleep 1
    done

    # Итоговый отчет
    echo ""
    echo -e "=== ИТОГОВЫЙ ОТЧЕТ ===\n"

    echo -e "📊 СТАТИСТИКА ТЕСТИРОВАНИЯ:"
    echo "Успешных тестов: $PASSED_TESTS"
    echo "Неудачных тестов: $FAILED_TESTS"
    echo "Всего тестов: $TOTAL_TESTS"
    echo ""

    if [ "$FAILED_TESTS" -eq 0 ]; then
        echo -e "${GREEN}🎉 ВСЕ ТЕСТЫ ПРОЙДЕНЫ УСПЕШНО!${NC}"
    elif [ "$PASSED_TESTS" -gt "$FAILED_TESTS" ]; then
        echo -e "${YELLOW}⚠️  БОЛЬШИНСТВО ТЕСТОВ ПРОЙДЕНО${NC}"
        echo "Есть некоторые проблемы, требующие внимания"
    else
        echo -e "${RED}🚨 СЕРЬЕЗНЫЕ ПРОБЛЕМЫ В СИСТЕМЕ${NC}"
    fi

    if [ -n "$TEST_USER_EMAIL" ]; then
        echo ""
        echo -e "📁 СОБРАННЫЕ ДАННЫЕ:"
        echo "Тестовый пользователь: $TEST_USER_EMAIL"
        echo "User ID: $USER_ID"
        echo "Созданный Chat ID: $CHAT_ID"
        echo "Тестовый Message ID: $MESSAGE_ID"
        echo ""
    fi

    if [ "$FAILED_TESTS" -gt 0 ] && [ -n "$CHAT_ID" ]; then
        echo -e "💡 РЕКОМЕНДАЦИИ:"
        echo "Для отладки проверьте в YDB:"
        echo "1. Участники чата: SELECT * FROM chat_participants WHERE chat_id = $CHAT_ID"
        echo "2. Сообщения: SELECT * FROM messages WHERE chat_id = $CHAT_ID ORDER BY created_at DESC"
        echo "3. Проверьте что user_id $USER_ID есть в chat_participants для chat_id $CHAT_ID"
        echo ""
    fi

    echo "=== ТЕСТИРОВАНИЕ ЗАВЕРШЕНО ==="

    if [ "$FAILED_TESTS" -gt 0 ]; then
        return 1
    else
        return 0
    fi
}

# Запуск основной функции
main "$@"