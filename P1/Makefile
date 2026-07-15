.PHONY: all clean fclean re prune show

all:
	@docker build -t p1-host-mbekheir _mbekheir-host
	@docker build -t p1-router-mbekheir _mbekheir-router

clean:
	@docker rm -f p1-host-mbekheir p1-router-mbekheir || true

fclean:
	@docker rm -f p1-host-mbekheir p1-router-mbekheir || true
	@docker rmi -f p1-host-mbekheir p1-router-mbekheir || true

prune:
	@docker system prune -af

show:
	@docker ps -a | grep p1- || true
	@docker images | grep p1- || true

re: fclean all