module Types exposing (..)

{-
   ╔═══════════════════════════════════════════════════════════════════════════╗
   ║                              TYPES.ELM                                    ║
   ║                                                                           ║
   ║  This file defines all the "shapes" of data in our app.                   ║
   ║                                                                           ║
   ║  Think of types like containers with specific shapes:                     ║
   ║  - A "String" is a container that holds text                              ║
   ║  - A "List" is a container that holds multiple items                      ║
   ║  - A "Bool" is a container that holds True or False                       ║
   ║                                                                           ║
   ╚═══════════════════════════════════════════════════════════════════════════╝
-}

import Browser exposing (UrlRequest)
import Browser.Navigation exposing (Key)
import Http
import Url exposing (Url)



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                          FRONTEND MODEL                                   │
   │                                                                           │
   │  This is what the USER'S BROWSER remembers while using the app.           │
   │  Each person using the app has their own copy of this data.               │
   └───────────────────────────────────────────────────────────────────────────┘
-}


type alias FrontendModel =
    { key : Key

    -- ^ Navigation key (used internally by the browser - you can ignore this)
    , currentEntry : String

    -- ^ The text the user is currently typing in the journal input box
    , submittedEntries : List String

    -- ^ A list of all entries this user has submitted during their session
    --   (This gives them feedback that their submission worked!)
    , isSubmitting : Bool

    -- ^ Are we currently sending an entry to the server?
    --   True = waiting for response, False = ready for new entry
    }



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                          BACKEND MODEL                                    │
   │                                                                           │
   │  This is what the SERVER remembers. There's only ONE of these,            │
   │  shared by everyone using the app.                                        │
   │                                                                           │
   │  This is where we'll eventually store entries before sending              │
   │  them to Google Sheets!                                                   │
   └───────────────────────────────────────────────────────────────────────────┘
-}


type alias BackendModel =
    { allEntries : List String

    -- ^ Every journal entry ever submitted by anyone
    }



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                          FRONTEND MESSAGES                                │
   │                                                                           │
   │  These are all the EVENTS that can happen in the user's browser.          │
   │  When something happens (like a button click), we create a message.       │
   │                                                                           │
   │  THE DATA PIPELINE:                                                       │
   │  Event happens → Message created → Update function runs → Screen updates  │
   └───────────────────────────────────────────────────────────────────────────┘
-}


type FrontendMsg
    = UrlClicked UrlRequest
      -- ^ User clicked a link (built-in browser behavior)
    | UrlChanged Url
      -- ^ The page URL changed (built-in browser behavior)
    | UserTypedEntry String
      -- ^ User typed something in the journal text box
      --   The String contains ALL the text currently in the box
    | UserClickedSubmit
      -- ^ User clicked the "Submit" button
    | NoOpFrontendMsg



-- ^ A "do nothing" message (useful as a placeholder)
{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                          TO BACKEND                                       │
   │                                                                           │
   │  Messages that travel FROM the user's browser TO the server.              │
   │                                                                           │
   │  This is like putting a letter in the mail:                               │
   │  User's Browser  ──────────────────────────►  Server                      │
   └───────────────────────────────────────────────────────────────────────────┘
-}


type ToBackend
    = SubmitJournalEntry String
      -- ^ Send a journal entry to the server to be saved
      --   The String is the text of the entry
    | NoOpToBackend



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                          BACKEND MESSAGES                                 │
   │                                                                           │
   │  Events that happen ON THE SERVER (not in anyone's browser).              │
   │  For example: server started, timer went off, received data, etc.         │
   │                                                                           │
   │  GOOGLE SHEETS INTEGRATION:                                               │
   │  When we send data to Google Sheets, eventually we get a response back.   │
   │  That response arrives here as a message!                                 │
   │                                                                           │
   │  THE DATA PIPELINE (External API):                                        │
   │                                                                           │
   │    Our Server                            Google Sheets                    │
   │    ──────────                            ─────────────                    │
   │         │                                     │                           │
   │         │  ──── HTTP POST request ────►       │                           │
   │         │                                     │                           │
   │         │  ◄─── HTTP response ─────────       │                           │
   │         │       (arrives as BackendMsg)       │                           │
   │                                                                           │
   └───────────────────────────────────────────────────────────────────────────┘
-}


type BackendMsg
    = GoogleSheetsResponse (Result Http.Error String)
      -- ^ Response from Google Sheets after we tried to save an entry
      --   Result can be either:
      --     Ok "..." = success! (contains response text)
      --     Err ...  = something went wrong
    | NoOpBackendMsg



{-
   ┌───────────────────────────────────────────────────────────────────────────┐
   │                          TO FRONTEND                                      │
   │                                                                           │
   │  Messages that travel FROM the server BACK TO the user's browser.         │
   │                                                                           │
   │  This is like receiving a reply in the mail:                              │
   │  Server  ──────────────────────────►  User's Browser                      │
   └───────────────────────────────────────────────────────────────────────────┘
-}


type ToFrontend
    = EntrySubmittedSuccessfully String
      -- ^ Server confirms: "Got your entry!" and sends back what was saved
      --   The String is the entry text (so we can show it in the list)
    | NoOpToFrontend
