package it.marcodev.models;

public class Board
{
    //shipsPlayer sarà un array di 5 navi con coordinate di inizio in input dal client(status iniziale sempre INTACT)
    //quindi la classe verrà utilizzata dopo il controllo di un corretto inserimento delle navi

    //per adattarlo alla risposta che daremo del campo board e al tipo di player 
    //che sta giocando inseriremo i colpi in questo modo in GameManager:

    //private Map<"uuid utente" : List<Hit>> colpiPlayers = new HashMap<>();

    //inizializzato con i due uuid utente della partita e ArrayList vuoti.
    //questo è flessibile sia con l'inserimento e controllo dei colpi e risposta della situazione della partita, infatti:
    //1) per controllare se il colpo già è presente, basta prendere la lista del player corrente e vedere se
    //le coordinate sono già presenti al suo interno

    //2) se dovessimo inviare lo status della partita possiamo formattare i dati, sono sempre presenti fino alla fine della
    //partita e identificando univocamente i player in partita inviando i dati corretti.

    //3) se è il turno di player 1 e player 2 vuole vedere lo stato della partita può farlo senza problemi, basta 
    //fare delle funzioni syncronized getState(Player player){...} e syncronized shoot(Hit hit){...} all'interno di 
    //

    /*
    
    //Il campo Board è inviato con questo formato
    formato generale di ritorno totale

    {
        //le mie navi
        "myShips":
            {
                "CARRIER":   ["HIT", "INTACT", "INTACT", "INTACT", "INTACT"],
                "BATTLESHIP": ["SUNK", "SUNK", "SUNK", "SUNK"],
                "DESTROYER": ["INTACT", "INTACT"],
                ...
            },
        
        //i miei colpi
        "myShots":
            [
                { "x": 3, "y": 4, "status": "HIT" },
                { "x": 0, "y": 0, "status": "MISS" },
                 ...
            ]
    }

    Le due entità saranno due strutture dati apparte, appartenenti dentro un record,
    il record è specifico per l'invio di dati della partita durante la partita

    public record CurrentSituation(
                                    GameStatus status,
                                    String yourTurn,
                                    map<GameShips/String, GameCellStatus[]> myShips, 
                                    List<Hit> myShots)
                                    {}

    myShips è estrapolabile facilmente da shipsPlayer, la variabile Ship.type è la chiave e hitsShip è il valore
    myShots è ottenuto da  colpiPlayers in GameManagers, è la lista.

    La creazione del dto quindi è un semplice record con strutture dati

    */

    private Ship[] shipsPlayer;

    public Board(Ship[] shipsPlayer)
    {
        this.shipsPlayer = shipsPlayer;
    }

    public Ship[] getShipsPlayer(){return shipsPlayer.clone();}
    public int getLength(){return shipsPlayer.length;}
}
