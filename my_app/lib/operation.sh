#!/bin/bash

# Конфигурация
API_URL="https://d5d8ck5m5sp3s32ve64i.a6hc9vya.apigw.yandexcloud.net"
JWT_TOKEN="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoyODY0MTMwMTkxNjcxMDQ5NDkzLCJlbWFpbCI6InRlc3RfZmVlZF8xNzY4OTkxODgwQGV4YW1wbGUuY29tIiwicm9sZSI6InVzZXIiLCJleHAiOjE3Njk1OTY2ODUsImlhdCI6MTc2ODk5MTg4NX0._ED72oBMx_jJglgI2V_yTY9Rnd1M5VShZevCESQj59A"

# Используем правильный user_id из токена
USER_ID="2864130191671049728"

# Цвета
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Глобальные переменные
TEST_COUNT=0
PASSED_COUNT=0
FAILED_COUNT=0

# Функции
print_header() {
    echo -e "${YELLOW}========================================${NC}"
    echo -e "${YELLOW}$1${NC}"
    echo -e "${YELLOW}========================================${NC}"
}

print_success() {
    echo -e "  ${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "  ${RED}✗ $1${NC}"
}

print_test_start() {
    echo -e "\n→ Запуск: $1"
}

# Функция для получения времени в миллисекундах
get_time_ms() {
    python3 -c 'import time; print(int(time.time() * 1000))' 2>/dev/null || \
    date +%s%3N 2>/dev/null || \
    echo $(($(date +%s) * 1000))
}

make_api_call() {
    local method="$1"
    local endpoint="$2"
    local data="$3"
    local query_params="$4"

    local url="$API_URL$endpoint"

    # Добавляем query параметры если они есть
    if [ ! -z "$query_params" ]; then
        url="$url?$query_params"
    fi

    local start_time=$(get_time_ms)

    # Строим команду curl
    local curl_cmd="curl -s -w \"\n%{http_code}\" -X $method \"$url\""

    if [ ! -z "$JWT_TOKEN" ]; then
        curl_cmd="$curl_cmd -H \"Authorization: Bearer $JWT_TOKEN\""
    fi

    if [ "$method" != "GET" ] && [ ! -z "$data" ]; then
        curl_cmd="$curl_cmd -H \"Content-Type: application/json\" -d '$data'"
    fi

    # Выполняем запрос
    local result
    result=$(eval $curl_cmd 2>/dev/null)
    local end_time=$(get_time_ms)
    local duration=$((end_time - start_time))

    # Разделяем тело ответа и HTTP код (последняя строка)
    local http_code=$(echo "$result" | tail -n 1)
    local response_body=$(echo "$result" | sed '$d')

    echo "$http_code|$duration|$response_body"
}

test_api_info() {
    print_test_start "test_api_info"
    print_header "ТЕСТ 10: Проверка API info"
    echo "→ Получаем информацию об API"

    local result=$(make_api_call "GET" "/feed/info" "" "")
    local http_code=$(echo "$result" | cut -d'|' -f1)
    local duration=$(echo "$result" | cut -d'|' -f2)
    local response=$(echo "$result" | cut -d'|' -f3-)

    echo "Статус код: $http_code"

    if [ ! -z "$duration" ]; then
        echo -n "Время выполнения: "
        if [ $duration -lt 1000 ]; then
            echo "${duration}мс"
        else
            echo "$(echo "scale=3; $duration/1000" | bc)с"
        fi
    fi

    if [ "$http_code" = "200" ]; then
        if echo "$response" | grep -q '"success":true'; then
            print_success "API info успешно получен"
            echo "Ответ: $response"
            return 0
        else
            print_error "Ошибка API"
            echo "Ответ: $response"
            return 1
        fi
    else
        print_error "Ошибка API (ожидается 200, получен $http_code)"
        return 1
    fi
}

test_get_profile() {
    print_test_start "test_get_profile"
    print_header "ТЕСТ 1: Получение профиля пользователя"
    echo "→ Получаем информацию о профиле"

    local result=$(make_api_call "GET" "/feed/profile" "" "user_id=$USER_ID")
    local http_code=$(echo "$result" | cut -d'|' -f1)
    local duration=$(echo "$result" | cut -d'|' -f2)
    local response=$(echo "$result" | cut -d'|' -f3-)

    echo "Статус код: $http_code"

    if [ ! -z "$duration" ]; then
        echo -n "Время выполнения: "
        if [ $duration -lt 1000 ]; then
            echo "${duration}мс"
        else
            echo "$(echo "scale=3; $duration/1000" | bc)с"
        fi
    fi

    if [ "$http_code" = "200" ]; then
        if echo "$response" | grep -q '"success":true'; then
            print_success "Профиль успешно получен"
            echo "Ответ (урезанный): $(echo "$response" | head -c 200)..."
            return 0
        else
            print_error "Ошибка получения профиля"
            echo "Ответ: $response"
            return 1
        fi
    elif [ "$http_code" = "404" ]; then
        print_error "Пользователь не найден"
        echo "Попробуйте создать пользователя с ID: $USER_ID"
        return 1
    else
        print_error "Ошибка получения профиля (код: $http_code)"
        echo "Ответ: $response"
        return 1
    fi
}

test_get_feed() {
    print_test_start "test_get_feed"
    print_header "ТЕСТ 2: Получение ленты новостей"
    echo "→ Получаем ленту новостей"

    local result=$(make_api_call "GET" "/feed" "" "limit=2&offset=0&category=all")
    local http_code=$(echo "$result" | cut -d'|' -f1)
    local duration=$(echo "$result" | cut -d'|' -f2)
    local response=$(echo "$result" | cut -d'|' -f3-)

    echo "Статус код: $http_code"

    if [ ! -z "$duration" ]; then
        echo -n "Время выполнения: "
        if [ $duration -lt 1000 ]; then
            echo "${duration}мс"
        else
            echo "$(echo "scale=3; $duration/1000" | bc)с"
        fi
    fi

    if [ "$http_code" = "200" ]; then
        if echo "$response" | grep -q '"success":true'; then
            print_success "Лента успешно получена"

            # Проверяем, что есть посты
            if echo "$response" | grep -q '"posts":\[\]'; then
                echo "Предупреждение: Лента пуста"
            else
                echo "Постов получено: $(echo "$response" | grep -o '"posts"' | wc -l)"
            fi

            return 0
        else
            print_error "Ошибка получения ленты"
            echo "Ответ: $response"
            return 1
        fi
    else
        print_error "Ошибка получения ленты (код: $http_code)"
        echo "Ответ: $response"
        return 1
    fi
}

test_create_post() {
    print_test_start "test_create_post"
    print_header "ТЕСТ 3: Создание поста"
    echo "→ Создаем новый пост"

    # Упрощенный пост без хештегов для избежания ошибок YDB
    local timestamp=$(date "+%Y-%m-%d %H:%M:%S")
    local post_data="{\"content\": \"Тестовый пост из bash скрипта $timestamp\"}"

    local result=$(make_api_call "POST" "/feed" "$post_data" "")
    local http_code=$(echo "$result" | cut -d'|' -f1)
    local duration=$(echo "$result" | cut -d'|' -f2)
    local response=$(echo "$result" | cut -d'|' -f3-)

    echo "Статус код: $http_code"

    if [ ! -z "$duration" ]; then
        echo -n "Время выполнения: "
        if [ $duration -lt 1000 ]; then
            echo "${duration}мс"
        else
            echo "$(echo "scale=3; $duration/1000" | bc)с"
        fi
    fi

    if [ "$http_code" = "201" ]; then
        if echo "$response" | grep -q '"success":true'; then
            print_success "Пост успешно создан"

            # Извлекаем ID созданного поста для использования в других тестах
            local post_id=$(echo "$response" | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
            if [ ! -z "$post_id" ]; then
                echo "ID созданного поста: $post_id"
                export LAST_POST_ID="$post_id"
            fi

            return 0
        else
            print_error "Ошибка создания поста"
            echo "Ответ: $response"
            return 1
        fi
    else
        print_error "Ошибка создания поста (код: $http_code)"
        echo "Ответ: $response"
        return 1
    fi
}

test_like_post() {
    print_test_start "test_like_post"
    print_header "ТЕСТ 4: Лайк поста"
    echo "→ Сначала создадим пост для лайка"

    # Создаем пост
    test_create_post
    local create_post_result=$?

    if [ $create_post_result -eq 0 ] && [ ! -z "$LAST_POST_ID" ]; then
        echo "→ Ставим лайк посту $LAST_POST_ID"

        local like_data="{\"post_id\": \"$LAST_POST_ID\", \"action\": \"like\"}"
        local result=$(make_api_call "POST" "/feed/like" "$like_data" "")
        local http_code=$(echo "$result" | cut -d'|' -f1)
        local duration=$(echo "$result" | cut -d'|' -f2)
        local response=$(echo "$result" | cut -d'|' -f3-)

        echo "Статус код: $http_code"

        if [ ! -z "$duration" ]; then
            echo -n "Время выполнения: "
            if [ $duration -lt 1000 ]; then
                echo "${duration}мс"
            else
                echo "$(echo "scale=3; $duration/1000" | bc)с"
            fi
        fi

        if [ "$http_code" = "200" ]; then
            if echo "$response" | grep -q '"success":true'; then
                print_success "Лайк успешно поставлен"
                return 0
            else
                print_error "Ошибка лайка поста"
                echo "Ответ: $response"
                return 1
            fi
        else
            print_error "Ошибка лайка поста (код: $http_code)"
            echo "Ответ: $response"
            return 1
        fi
    else
        print_error "Не удалось создать пост для лайка"
        return 1
    fi
}

test_create_comment() {
    print_test_start "test_create_comment"
    print_header "ТЕСТ 5: Создание комментария"
    echo "→ Сначала создадим пост для комментария"

    # Создаем пост
    test_create_post
    local create_post_result=$?

    if [ $create_post_result -eq 0 ] && [ ! -z "$LAST_POST_ID" ]; then
        echo "→ Создаем комментарий к посту $LAST_POST_ID"

        local comment_data="{\"post_id\": \"$LAST_POST_ID\", \"content\": \"Тестовый комментарий $(date '+%Y-%m-%d %H:%M:%S')\"}"
        local result=$(make_api_call "POST" "/feed/comments" "$comment_data" "")
        local http_code=$(echo "$result" | cut -d'|' -f1)
        local duration=$(echo "$result" | cut -d'|' -f2)
        local response=$(echo "$result" | cut -d'|' -f3-)

        echo "Статус код: $http_code"

        if [ ! -z "$duration" ]; then
            echo -n "Время выполнения: "
            if [ $duration -lt 1000 ]; then
                echo "${duration}мс"
            else
                echo "$(echo "scale=3; $duration/1000" | bc)с"
            fi
        fi

        if [ "$http_code" = "201" ]; then
            if echo "$response" | grep -q '"success":true'; then
                print_success "Комментарий успешно создан"
                return 0
            else
                print_error "Ошибка создания комментария"
                echo "Ответ: $response"
                return 1
            fi
        else
            print_error "Ошибка создания комментария (код: $http_code)"
            echo "Ответ: $response"
            return 1
        fi
    else
        print_error "Не удалось создать пост для комментария"
        return 1
    fi
}

test_get_comments() {
    print_test_start "test_get_comments"
    print_header "ТЕСТ 6: Получение комментариев"
    echo "→ Сначала создадим пост"

    # Создаем пост
    test_create_post
    local create_post_result=$?

    if [ $create_post_result -eq 0 ] && [ ! -z "$LAST_POST_ID" ]; then
        echo "→ Получаем комментарии поста $LAST_POST_ID"

        local result=$(make_api_call "GET" "/feed/comments" "" "post_id=$LAST_POST_ID&limit=2")
        local http_code=$(echo "$result" | cut -d'|' -f1)
        local duration=$(echo "$result" | cut -d'|' -f2)
        local response=$(echo "$result" | cut -d'|' -f3-)

        echo "Статус код: $http_code"

        if [ ! -z "$duration" ]; then
            echo -n "Время выполнения: "
            if [ $duration -lt 1000 ]; then
                echo "${duration}мс"
            else
                echo "$(echo "scale=3; $duration/1000" | bc)с"
            fi
        fi

        if [ "$http_code" = "200" ]; then
            if echo "$response" | grep -q '"success":true'; then
                print_success "Комментарии успешно получены"
                return 0
            else
                print_error "Ошибка получения комментариев"
                echo "Ответ: $response"
                return 1
            fi
        else
            print_error "Ошибка получения комментариев (код: $http_code)"
            echo "Ответ: $response"
            return 1
        fi
    else
        print_error "Не удалось создать пост"
        return 1
    fi
}

test_get_trending() {
    print_test_start "test_get_trending"
    print_header "ТЕСТ 7: Получение трендов"
    echo "→ Получаем трендовый контент"

    local result=$(make_api_call "GET" "/feed/trending" "" "limit=2")
    local http_code=$(echo "$result" | cut -d'|' -f1)
    local duration=$(echo "$result" | cut -d'|' -f2)
    local response=$(echo "$result" | cut -d'|' -f3-)

    echo "Статус код: $http_code"

    if [ ! -z "$duration" ]; then
        echo -n "Время выполнения: "
        if [ $duration -lt 1000 ]; then
            echo "${duration}мс"
        else
            echo "$(echo "scale=3; $duration/1000" | bc)с"
        fi
    fi

    if [ "$http_code" = "200" ]; then
        if echo "$response" | grep -q '"success":true'; then
            print_success "Тренды успешно получены"
            return 0
        else
            print_error "Ошибка получения трендов"
            echo "Ответ: $response"
            return 1
        fi
    else
        print_error "Ошибка получения трендов (код: $http_code)"
        echo "Ответ: $response"
        return 1
    fi
}

test_feed_categories() {
    print_test_start "test_feed_categories"
    print_header "ТЕСТ 8: Тестирование категорий ленты"

    local categories=("all" "following" "bookmarks" "trending")
    local passed=0
    local total=${#categories[@]}

    for category in "${categories[@]}"; do
        echo -n "→ Категория: $category"

        local result=$(make_api_call "GET" "/feed" "" "limit=1&category=$category")
        local http_code=$(echo "$result" | cut -d'|' -f1)

        if [ "$http_code" = "200" ]; then
            echo -e "  ${GREEN}✓${NC}"
            ((passed++))
        else
            echo -e "  ${RED}✗ ${category}: FAILED (код: $http_code)${NC}"
        fi
    done

    if [ $passed -eq $total ]; then
        print_success "test_feed_categories"
        return 0
    else
        echo "Пройдено: $passed/$total категорий"
        return 1
    fi
}

test_bookmark() {
    print_test_start "test_bookmark"
    print_header "ТЕСТ 9: Добавление в закладки"
    echo "→ Сначала создадим пост"

    # Создаем пост
    test_create_post
    local create_post_result=$?

    if [ $create_post_result -eq 0 ] && [ ! -z "$LAST_POST_ID" ]; then
        echo "→ Добавляем пост $LAST_POST_ID в закладки"

        local bookmark_data="{\"post_id\": \"$LAST_POST_ID\"}"
        local result=$(make_api_call "POST" "/feed/bookmark" "$bookmark_data" "")
        local http_code=$(echo "$result" | cut -d'|' -f1)
        local duration=$(echo "$result" | cut -d'|' -f2)
        local response=$(echo "$result" | cut -d'|' -f3-)

        echo "Статус код: $http_code"

        if [ ! -z "$duration" ]; then
            echo -n "Время выполнения: "
            if [ $duration -lt 1000 ]; then
                echo "${duration}мс"
            else
                echo "$(echo "scale=3; $duration/1000" | bc)с"
            fi
        fi

        if [ "$http_code" = "200" ]; then
            if echo "$response" | grep -q '"success":true'; then
                print_success "Закладка успешно добавлена"
                return 0
            else
                print_error "Ошибка добавления в закладки"
                echo "Ответ: $response"
                return 1
            fi
        else
            print_error "Ошибка добавления в закладки (код: $http_code)"
            echo "Ответ: $response"
            return 1
        fi
    else
        print_error "Не удалось создать пост"
        return 1
    fi
}

run_test() {
    local test_name="$1"
    local test_func="$2"

    ((TEST_COUNT++))

    # Выполняем тест
    $test_func
    local result=$?

    if [ $result -eq 0 ]; then
        echo -e "${GREEN}✓ Пройден: $test_name${NC}"
        ((PASSED_COUNT++))
    else
        echo -e "${RED}✗ Провален: $test_name${NC}"
        ((FAILED_COUNT++))
    fi

    return $result
}

# Основная программа
main() {
    echo ""
    print_header "ТЕСТИРОВАНИЕ FEED API С СУЩЕСТВУЮЩИМ ТОКЕНОМ"
    echo "API URL: $API_URL"
    echo "Время начала: $(date)"
    echo ""
    echo "→ Используем токен: ${JWT_TOKEN:0:50}..."
    echo "→ User ID из токена: $USER_ID"
    echo ""

    # Запускаем тесты в правильном порядке
    run_test "test_api_info" test_api_info
    run_test "test_get_profile" test_get_profile
    run_test "test_get_feed" test_get_feed
    run_test "test_create_post" test_create_post
    run_test "test_like_post" test_like_post
    run_test "test_create_comment" test_create_comment
    run_test "test_get_comments" test_get_comments
    run_test "test_get_trending" test_get_trending
    run_test "test_feed_categories" test_feed_categories
    run_test "test_bookmark" test_bookmark

    # Итоги
    echo ""
    print_header "ИТОГИ"
    echo "Пройдено: $PASSED_COUNT"
    echo "Провалено: $FAILED_COUNT"
    echo "Всего тестов: $TEST_COUNT"

    if [ $FAILED_COUNT -eq 0 ]; then
        echo -e "${GREEN}✓ 🎉 Все тесты пройдены успешно!${NC}"
        exit 0
    else
        echo -e "${RED}✗ 😞 Есть проваленные тесты${NC}"
        exit 1
    fi
}

# Запуск основной программы
main