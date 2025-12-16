module Frontend exposing (..)

{-
   ╔═══════════════════════════════════════════════════════════════════════════╗
   ║                            FRONTEND.ELM                                   ║
   ║                                                                           ║
   ║  This file controls what the USER sees and interacts with.                ║
   ║                                                                           ║
   ║  THE DATA PIPELINE IN ACTION:                                             ║
   ║                                                                           ║
   ║  1. VIEW: Displays data on screen (Model → HTML)                          ║
   ║  2. EVENT: User does something (click, type, etc.)                        ║
   ║  3. MESSAGE: Event creates a message describing what happened             ║
   ║  4. UPDATE: Message goes through update function                          ║
   ║  5. NEW MODEL: Update produces new data                                   ║
   ║  6. RE-RENDER: View runs again with new data                              ║
   ║                                                                           ║
   ║  This cycle repeats forever! Data flows in ONE direction.                 ║
   ╚═══════════════════════════════════════════════════════════════════════════╝
-}

import Browser exposing (UrlRequest(..))
import Browser.Navigation as Nav
import Html exposing (Html, button, div, h1, h2, input, li, p, text, textarea, ul)
import Html.Attributes exposing (disabled, placeholder, rows, style, type_, value)
import Html.Events exposing (onClick, onInput)
import Lamdera
import Types exposing (..)
import Url



{-
   This just says "our Model is the same as FrontendModel from Types.elm"
   It's a shorthand so we don't have to type "FrontendModel" everywhere.
-}


type alias Model =
    FrontendModel



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                              APP SETUP                                    │
   │                                                                           │
   │  This tells Lamdera how our app works:                                    │
   │  - init: What to show when the app first loads                            │
   │  - update: How to respond to user actions                                 │
   │  - view: How to display data on screen                                    │
   └───────────────────────────────────────────────────────────────────────────┘
-}


app =
    Lamdera.frontend
        { init = init
        , onUrlRequest = UrlClicked
        , onUrlChange = UrlChanged
        , update = update
        , updateFromBackend = updateFromBackend
        , subscriptions = \_ -> Sub.none
        , view = view
        }



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                              INIT                                         │
   │                                                                           │
   │  The STARTING STATE of our app.                                           │
   │  What does the user see when they first open the page?                    │
   └───────────────────────────────────────────────────────────────────────────┘
-}


init : Url.Url -> Nav.Key -> ( Model, Cmd FrontendMsg )
init url key =
    ( { key = key
      , currentEntry = "" -- Text box starts empty
      , submittedEntries = [] -- No entries submitted yet
      , isSubmitting = False -- Not currently sending anything
      }
    , Cmd.none
      -- No commands to run on startup
    )



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                              UPDATE                                       │
   │                                                                           │
   │  THE HEART OF THE DATA PIPELINE                                           │
   │                                                                           │
   │  This function takes:                                                     │
   │    1. A MESSAGE (what happened)                                           │
   │    2. The current MODEL (what we know)                                    │
   │                                                                           │
   │  And produces:                                                            │
   │    1. A NEW MODEL (updated data)                                          │
   │    2. COMMANDS (side effects like sending to server)                      │
   └───────────────────────────────────────────────────────────────────────────┘
-}


update : FrontendMsg -> Model -> ( Model, Cmd FrontendMsg )
update msg model =
    case msg of
        -- User typed something in the journal text box
        UserTypedEntry newText ->
            ( { model | currentEntry = newText }
              -- ^ Update the model: keep everything the same, but change currentEntry
            , Cmd.none
              -- ^ No commands needed - just updating local state
            )

        -- User clicked the Submit button
        UserClickedSubmit ->
            if String.isEmpty (String.trim model.currentEntry) then
                -- Don't submit empty entries!
                ( model, Cmd.none )

            else
                ( { model | isSubmitting = True }
                  -- ^ Mark that we're waiting for a response
                , Lamdera.sendToBackend (SubmitJournalEntry model.currentEntry)
                  -- ^ SEND THE ENTRY TO THE SERVER!
                  --   This is the magic of Lamdera - one line to send data!
                )

        -- Browser navigation (you can ignore these for now)
        UrlClicked urlRequest ->
            case urlRequest of
                Internal url ->
                    ( model, Nav.pushUrl model.key (Url.toString url) )

                External url ->
                    ( model, Nav.load url )

        UrlChanged _ ->
            ( model, Cmd.none )

        NoOpFrontendMsg ->
            ( model, Cmd.none )



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                          UPDATE FROM BACKEND                              │
   │                                                                           │
   │  What happens when the SERVER sends us a message?                         │
   │  This is the "reply" part of our conversation with the server.            │
   └───────────────────────────────────────────────────────────────────────────┘
-}


updateFromBackend : ToFrontend -> Model -> ( Model, Cmd FrontendMsg )
updateFromBackend msg model =
    case msg of
        -- Server confirmed our entry was saved!
        EntrySubmittedSuccessfully savedEntry ->
            ( { model
                | currentEntry = ""

                -- ^ Clear the text box for the next entry
                , submittedEntries = savedEntry :: model.submittedEntries

                -- ^ Add the new entry to the TOP of our list
                , isSubmitting = False

                -- ^ We're done submitting
              }
            , Cmd.none
            )

        NoOpToFrontend ->
            ( model, Cmd.none )



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                              VIEW                                         │
   │                                                                           │
   │  How do we DISPLAY our data?                                              │
   │                                                                           │
   │  This function takes the MODEL and produces HTML.                         │
   │  Every time the model changes, this runs again!                           │
   └───────────────────────────────────────────────────────────────────────────┘
-}


view : Model -> Browser.Document FrontendMsg
view model =
    { title = "Journal → Google Sheets"
    , body =
        [ div
            [ style "max-width" "600px"
            , style "margin" "0 auto"
            , style "padding" "40px 20px"
            , style "font-family" "system-ui, -apple-system, sans-serif"
            ]
            [ -- Title
              h1
                [ style "color" "#2c3e50"
                , style "margin-bottom" "10px"
                ]
                [ text "📓 Simple Journal" ]

            -- Subtitle explaining what this does
            , p
                [ style "color" "#7f8c8d"
                , style "margin-bottom" "30px"
                ]
                [ text "Write your thoughts. They'll be saved to a Google Sheet!" ]

            -- The journal entry text area
            , viewJournalInput model

            -- The submit button
            , viewSubmitButton model

            -- List of submitted entries (for feedback)
            , viewSubmittedEntries model
            ]
        ]
    }



{-
   The text area where users type their journal entry
-}


viewJournalInput : Model -> Html FrontendMsg
viewJournalInput model =
    textarea
        [ placeholder "What's on your mind today?"
        , value model.currentEntry

        -- ^ This connects the text box to our model!
        --   Whatever is in model.currentEntry appears in the box.
        , onInput UserTypedEntry

        -- ^ When user types, create a UserTypedEntry message
        --   containing all the text in the box
        , rows 5
        , disabled model.isSubmitting

        -- ^ Disable while submitting (prevent double-submit)
        , style "width" "100%"
        , style "padding" "15px"
        , style "font-size" "16px"
        , style "border" "2px solid #ecf0f1"
        , style "border-radius" "8px"
        , style "resize" "vertical"
        , style "box-sizing" "border-box"
        ]
        []



{-
   The submit button
-}


viewSubmitButton : Model -> Html FrontendMsg
viewSubmitButton model =
    button
        [ onClick UserClickedSubmit

        -- ^ When clicked, create a UserClickedSubmit message
        , disabled (model.isSubmitting || String.isEmpty (String.trim model.currentEntry))

        -- ^ Disable if: currently submitting OR text box is empty
        , style "margin-top" "15px"
        , style "padding" "12px 30px"
        , style "font-size" "16px"
        , style "background-color"
            (if model.isSubmitting then
                "#95a5a6"

             else
                "#3498db"
            )
        , style "color" "white"
        , style "border" "none"
        , style "border-radius" "6px"
        , style "cursor"
            (if model.isSubmitting then
                "wait"

             else
                "pointer"
            )
        ]
        [ text
            (if model.isSubmitting then
                "Saving..."

             else
                "Save Entry 📝"
            )
        ]



{-
   Show the list of entries that have been submitted
   (So users know their submission worked!)
-}


viewSubmittedEntries : Model -> Html FrontendMsg
viewSubmittedEntries model =
    if List.isEmpty model.submittedEntries then
        -- Don't show anything if there are no entries yet
        text ""

    else
        div
            [ style "margin-top" "40px" ]
            [ h2
                [ style "color" "#27ae60"
                , style "font-size" "18px"
                ]
                [ text "✅ Saved Entries" ]
            , ul
                [ style "list-style-type" "none"
                , style "padding" "0"
                ]
                (List.map viewSingleEntry model.submittedEntries)
            ]



{-
   Display a single entry in the list
-}


viewSingleEntry : String -> Html FrontendMsg
viewSingleEntry entryText =
    li
        [ style "background-color" "#f8f9fa"
        , style "padding" "12px 15px"
        , style "margin-bottom" "8px"
        , style "border-radius" "6px"
        , style "border-left" "4px solid #27ae60"
        ]
        [ text entryText ]
