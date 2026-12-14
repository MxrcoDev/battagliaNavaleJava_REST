package it.marcodev.resources;

import it.marcodev.dto.responseDTO.CreatePollingResponse;
import it.marcodev.enums.GameResult;
import it.marcodev.enums.GameStatus;
import it.marcodev.filters.Auth;
import it.marcodev.models.Game;
import it.marcodev.models.Player;
import it.marcodev.services.GameService;
import it.marcodev.services.ShortPollingService;
import jakarta.ws.rs.GET;
import jakarta.ws.rs.Path;
import jakarta.ws.rs.PathParam;
import jakarta.ws.rs.Produces;
import jakarta.ws.rs.container.ContainerRequestContext;
import jakarta.ws.rs.core.Context;
import jakarta.ws.rs.core.MediaType;
import jakarta.ws.rs.core.Response;

//permette di ottenere tutte le info presenti nella partita
//in questo caso, la simulazione del polling è fatto facendo richieste
//ogni volta che cè un effettivo cambio di stato nella partita
@Path("short-polling")
public class ShortPollingResource
{

    private final ShortPollingService pollingService = ShortPollingService.getInstance();
    private final GameService gameService = GameService.getInstance();

    @Context
    private ContainerRequestContext r;

    @GET
    @Path("/games/{gameId}/status")
    @Produces(MediaType.APPLICATION_JSON)
    public Response status(@PathParam("gameId") int gameId)
    {
        Player player = Auth.check(r);
        Game game = gameService.getGameById(gameId);

        if(game == null)
            return Response.status(Response.Status.BAD_REQUEST)
                           .entity(GameResult.GAME_NOT_FOUND).build();

        if(!gameService.inGame(game, player))
            return Response.status(Response.Status.FORBIDDEN)
                           .entity(GameResult.INVALID_PLAYER).build();

        CreatePollingResponse response = pollingService.statusToDTO(game, player);

        if(response != null && response.getGameStatus() == GameStatus.FINISHED)
            if (game.bothPlayerFinished(player.getUuid())) 
                gameService.removeFinishedGame(game);
        
        return Response.status(Response.Status.OK)
                       .entity(response).build();
    }
}