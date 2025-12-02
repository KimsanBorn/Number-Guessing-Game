#!/bin/bash

PSQL="psql --username=freecodecamp --dbname=number_guess -t --no-align -c"

echo "Enter your username:"
read USERNAME

# Get user data
USER_DATA=$($PSQL "SELECT user_id, games_played, best_game FROM users WHERE username='$USERNAME'")

if [[ -z $USER_DATA ]]; then
    # New user
    $PSQL "INSERT INTO users(username) VALUES('$USERNAME')" > /dev/null
    echo "Welcome, $USERNAME! It looks like this is your first time here."
    USER_ID=$($PSQL "SELECT user_id FROM users WHERE username='$USERNAME'")
else
    # Existing user
    IFS='|' read -r USER_ID GAMES_PLAYED BEST_GAME <<< "$USER_DATA"
    echo "Welcome back, $USERNAME! You have played $GAMES_PLAYED games, and your best game took $BEST_GAME guesses."
fi

# Generate secret number
SECRET_NUMBER=$(( RANDOM % 1000 + 1 ))
GUESS_COUNT=0

echo "Guess the secret number between 1 and 1000:"

# Guessing loop
while true; do
    read GUESS
    ((GUESS_COUNT++))
    
    # Check if input is integer
    if [[ ! $GUESS =~ ^[0-9]+$ ]]; then
        echo "That is not an integer, guess again:"
        ((GUESS_COUNT--))
        continue
    fi
    
    # Compare guess
    if [[ $GUESS -eq $SECRET_NUMBER ]]; then
        echo "You guessed it in $GUESS_COUNT tries. The secret number was $SECRET_NUMBER. Nice job!"
        break
    elif [[ $GUESS -lt $SECRET_NUMBER ]]; then
        echo "It's higher than that, guess again:"
    else
        echo "It's lower than that, guess again:"
    fi
done

# Update database
$PSQL "INSERT INTO games(user_id, secret_number, guesses) VALUES($USER_ID, $SECRET_NUMBER, $GUESS_COUNT)" > /dev/null
$PSQL "UPDATE users SET games_played = games_played + 1 WHERE user_id = $USER_ID" > /dev/null

# Update best game
CURRENT_BEST=$($PSQL "SELECT best_game FROM users WHERE user_id = $USER_ID")
if [[ -z $CURRENT_BEST ]] || [[ $GUESS_COUNT -lt $CURRENT_BEST ]]; then
    $PSQL "UPDATE users SET best_game = $GUESS_COUNT WHERE user_id = $USER_ID" > /dev/null
fi
