class FilterModule(object):
    def filters(self):
        return {
            'format_nic_mac': self.format_nic_mac,
        }

    def format_nic_mac(self, nics):
        if not isinstance(nics, dict):
            return []
            
        return [[key, nic.get("mac")] 
                for key, nic in nics.items() 
                if nic.get("mac")
               ]