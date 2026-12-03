package it.marcodev.resources;

import it.marcodev.dto.CreatePlayerRequest;
import it.marcodev.models.Player;
import it.marcodev.services.PlayerService;
import jakarta.ws.rs.*;
import jakarta.ws.rs.core.*;


@Path("players")
@Produces(MediaType.APPLICATION_JSON)
@Consumes(MediaType.APPLICATION_JSON)
public class PlayerResource {

    private final PlayerService playerService = PlayerService.getInstance();

    @POST
    public Response createPlayer(CreatePlayerRequest request) {
        Player newPlayer = playerService.createPlayer(request.getUsername());

        return Response.status(Response.Status.CREATED)
                .entity(newPlayer)
                .build();
    }

    @GET
    @Path("/me")
    public Response getMe(@HeaderParam("Authorization") String authorization) {
        String token = authorization.substring(7).trim();

        Player player = playerService.getPlayerByUuid(token);

        return Response.ok(player).build();
    }
}
