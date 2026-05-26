#!/bin/bash

# Проверка аргументов
if [ $# -ne 2 ]; then
    echo "Usage: $0 <encrypt|decrypt> <file>"
    exit 1
fi

MODE=$1
FILE=$2

# Ключ шифрования из переменной окружения
if [ -z "$AES_KEY" ]; then
    echo "Error: AES_KEY environment variable is not set"
    exit 1
fi

# Функция для безопасного терминального ввода пароля (пример, но тут используем AES_KEY)
# В openssl enc можно передать ключ через -K (шестнадцатеричный) или использовать -pass
# Проще: передать ключ через -pass env:AES_KEY

case "$MODE" in
    encrypt)
        if [ ! -f "$FILE" ]; then
            echo "Error: File $FILE not found"
            exit 1
        fi
        OUTPUT="${FILE}.enc"
        openssl enc -aes-256-cbc -salt -pbkdf2 -pass env:AES_KEY -in "$FILE" -out "$OUTPUT"
        echo "Encrypted to $OUTPUT"
        ;;
    decrypt)
        if [ ! -f "$FILE" ]; then
            echo "Error: File $FILE not found"
            exit 1
        fi
        OUTPUT="${FILE%.enc}"
        # Если файл оканчивается на .enc, уберём его
        if [[ "$FILE" == *.enc ]]; then
            OUTPUT="${FILE%.enc}"
        else
            OUTPUT="${FILE}.dec"
        fi
        openssl enc -d -aes-256-cbc -pbkdf2 -pass env:AES_KEY -in "$FILE" -out "$OUTPUT"
        echo "Decrypted to $OUTPUT"
        ;;
    *)
        echo "Invalid mode. Use encrypt or decrypt"
        exit 1
        ;;
esac
