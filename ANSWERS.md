My approach

- Don't remove ingress-nginx yet. Set up the new Gateway API controller side by side with it, on its own IP address.
- Move things over one website/route at a time, not all at once.

Steps, in order

- Install the Gateway API pieces and turn on the new controller.
- Go through all 40 Ingress rules and sort them into two groups: simple ones (just routing traffic to a service) and tricky ones (using special nginx features like URL rewriting, rate limits, or login checks).
- Start with the simple ones. Move a few over, test them with real or fake traffic, and check nothing broke.
- Fix how SSL certificates are issued, since that setup needs to point to the new system too.
- Once a route is confirmed working, send more real traffic to it. Keep the old nginx setup running as a backup the whole time.
- Only remove ingress-nginx after every single route has been moved and tested.

What will likely break

- The special nginx settings (rewrites, custom rules, rate limiting) don't have an exact match in Gateway API — each one needs to be rebuilt by hand and tested.
- SSL certificates will stop renewing correctly until reconnected to the new setup.
- Things like "sticky sessions" or long-lived connections may behave differently and need extra configuration.
