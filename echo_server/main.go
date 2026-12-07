package main

import (
	"log"
	"net/http"

	"github.com/gorilla/websocket"
)

var upgrader = websocket.Upgrader{}

func main() {
	http.HandleFunc("/echo", func(w http.ResponseWriter, r *http.Request) {
		conn, err := upgrader.Upgrade(w, r, nil)
		if err != nil {
			log.Println("upgrade failed:", err)
			return
		}
		defer conn.Close()
		log.Println("client connected")

		for {
			mt, msg, err := conn.ReadMessage()
			if err != nil {
				log.Println("client disconnected:", err)
				return
			}
			log.Printf("received: %s", msg)
			conn.WriteMessage(mt, msg)
		}
	})

	log.Println("echo server listening on :8081")
	log.Fatal(http.ListenAndServe(":8081", nil))
}