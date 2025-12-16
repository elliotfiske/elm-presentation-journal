module Backend exposing (..)

{-
   ╔═══════════════════════════════════════════════════════════════════════════╗
   ║                            BACKEND.ELM                                    ║
   ║                                                                           ║
   ║  This file runs on the SERVER, not in the user's browser.                 ║
   ║                                                                           ║
   ║  THE DATA PIPELINE (Server Side):                                         ║
   ║                                                                           ║
   ║    User's Browser                         Server                          ║
   ║    ─────────────                          ──────                          ║
   ║         │                                    │                            ║
   ║         │  ──── ToBackend message ────►      │                            ║
   ║         │                                    │                            ║
   ║         │       (server processes it)        │                            ║
   ║         │                                    │                            ║
   ║         │  ◄─── ToFrontend message ────      │                            ║
   ║         │                                    │                            ║
   ║                                                                           ║
   ║  NOW WITH GOOGLE SHEETS INTEGRATION!                                      ║
   ║  When a user submits an entry, we also send it to a Google Sheet.         ║
   ╚═══════════════════════════════════════════════════════════════════════════╝
-}

import Http
import Lamdera exposing (ClientId, SessionId)
import Types exposing (..)



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                      GOOGLE SHEETS CONFIGURATION                          │
   │                                                                           │
   │  This is the URL of our Google Apps Script that accepts journal entries   │
   │  and appends them to a Google Sheet.                                      │
   └───────────────────────────────────────────────────────────────────────────┘
-}


googleSheetsUrl : String
googleSheetsUrl =
    "https://script.google.com/macros/s/AKfycbx7M-fGP-QK6xvjlLi4yAg6CMhW2eJubPzYg3M-OC06IIFNWJfONjyGmV0grQhkI0fSgQ/exec"


type alias Model =
    BackendModel



{-
   Setup for the backend - similar to the frontend setup
-}


app =
    Lamdera.backend
        { init = init
        , update = update
        , updateFromFrontend = updateFromFrontend
        , subscriptions = \_ -> Sub.none
        }



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                              INIT                                         │
   │                                                                           │
   │  The starting state of the SERVER.                                        │
   │  This runs once when the server starts up.                                │
   └───────────────────────────────────────────────────────────────────────────┘
-}


init : ( Model, Cmd BackendMsg )
init =
    ( { allEntries = []

      -- ^ Start with no entries
      }
    , Cmd.none
    )



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                              UPDATE                                       │
   │                                                                           │
   │  Handle events that happen ON the server.                                 │
   │  (Not from users - things like timers, external API responses, etc.)      │
   │                                                                           │
   │  This is where we handle responses from Google Sheets!                    │
   └───────────────────────────────────────────────────────────────────────────┘
-}


update : BackendMsg -> Model -> ( Model, Cmd BackendMsg )
update msg model =
    case msg of
        -- Google Sheets sent us a response!
        GoogleSheetsResponse result ->
            case result of
                Ok _ ->
                    -- Success! The entry was saved to Google Sheets.
                    -- (We already confirmed to the user, so nothing more to do)
                    let
                        _ =
                            Debug.log "✅ Google Sheets" "Entry saved successfully!"
                    in
                    ( model, Cmd.none )

                Err error ->
                    -- Something went wrong. Log it for debugging.
                    -- (In a real app, we might want to retry or notify someone)
                    let
                        _ =
                            Debug.log "❌ Google Sheets error" error
                    in
                    ( model, Cmd.none )

        NoOpBackendMsg ->
            ( model, Cmd.none )



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                          UPDATE FROM FRONTEND                             │
   │                                                                           │
   │  THE HEART OF SERVER-SIDE DATA PIPELINE                                   │
   │                                                                           │
   │  When a user sends a message to the server, it arrives here!              │
   │                                                                           │
   │  Parameters:                                                              │
   │    - sessionId: Identifies the user's session (like a conversation ID)    │
   │    - clientId: Identifies their specific browser tab                      │
   │    - msg: The message they sent (ToBackend type)                          │
   │    - model: The current server state                                      │
   └───────────────────────────────────────────────────────────────────────────┘
-}


updateFromFrontend : SessionId -> ClientId -> ToBackend -> Model -> ( Model, Cmd BackendMsg )
updateFromFrontend sessionId clientId msg model =
    case msg of
        -- A user submitted a journal entry!
        SubmitJournalEntry entryText ->
            ( { model | allEntries = entryText :: model.allEntries }
              -- ^ Add this entry to the TOP of our list
            , Cmd.batch
                [ -- 1. Send confirmation back to the user immediately
                  --    (This makes the app feel fast and responsive!)
                  Lamdera.sendToFrontend clientId (EntrySubmittedSuccessfully entryText)

                -- 2. Also send the entry to Google Sheets
                --    (This happens in the background)
                , sendToGoogleSheets entryText
                ]
            )

        NoOpToBackend ->
            ( model, Cmd.none )



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                      SEND TO GOOGLE SHEETS                                │
   │                                                                           │
   │  This function creates an HTTP POST request to send an entry              │
   │  to our Google Sheets endpoint.                                           │
   │                                                                           │
   │  THE DATA PIPELINE (to external service):                                 │
   │                                                                           │
   │    entryText (String)                                                     │
   │         │                                                                 │
   │         ▼                                                                 │
   │    Http.post { ... }  ──────►  Google Sheets                              │
   │         │                            │                                    │
   │         │                            ▼                                    │
   │         │                      Adds row to sheet                          │
   │         │                            │                                    │
   │         ◄─────────────────────────────                                    │
   │         │                                                                 │
   │         ▼                                                                 │
   │    GoogleSheetsResponse (arrives in `update`)                             │
   │                                                                           │
   └───────────────────────────────────────────────────────────────────────────┘
-}


sendToGoogleSheets : String -> Cmd BackendMsg
sendToGoogleSheets entryText =
    Http.post
        { url = googleSheetsUrl
        , body = Http.stringBody "text/plain" entryText

        -- ^ Send the entry as plain text in the request body
        , expect = Http.expectString GoogleSheetsResponse

        -- ^ When we get a response, wrap it in a GoogleSheetsResponse message
        --   The response will arrive in our `update` function
        }
