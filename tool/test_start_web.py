import unittest
from start_web import select_ngrok_origin


class NgrokTests(unittest.TestCase):
    def tunnel(self, url='https://nova.ngrok-free.dev', addr='http://localhost:48676'):
        return {'proto': 'https', 'public_url': url, 'config': {'addr': addr}}

    def test_exact_local_tunnel(self):
        self.assertEqual(select_ngrok_origin({'tunnels': [self.tunnel(), self.tunnel(addr='http://localhost:9999')]}), 'https://nova.ngrok-free.dev')

    def test_rejects_missing_or_ambiguous_tunnels(self):
        for tunnels in ([], [self.tunnel(), self.tunnel(url='https://other.ngrok-free.dev')]):
            with self.assertRaises(RuntimeError): select_ngrok_origin({'tunnels': tunnels})

    def test_rejects_bad_public_or_private_urls(self):
        for url in ('http://nova.ngrok-free.dev', 'https://user:pass@nova.ngrok-free.dev', 'https://nova.ngrok-free.dev/path', 'https://nova.ngrok-free.dev?secret=x'):
            with self.assertRaises(RuntimeError): select_ngrok_origin({'tunnels': [self.tunnel(url=url)]})
        for addr in ('http://remote.example:48676', 'http://localhost:48676/another-app', 'http://localhost:48676?x=1'):
            with self.assertRaises(RuntimeError): select_ngrok_origin({'tunnels': [self.tunnel(addr=addr)]})


if __name__ == '__main__': unittest.main()
