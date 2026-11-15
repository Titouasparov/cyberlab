class SecurityObject {
    [System.Collections.Generic.List[object]]$Acls

    SecurityObject() {
        $this.Acls = [System.Collections.Generic.List[object]]::new()
    }

    SecurityObject([Acl[]]$acls) {
        $this.Acls = [System.Collections.Generic.List[object]]::new($acls)
    }

    [void]AddAcl([string]$PermissionString) {
        $this.Acls.Add($PermissionString)
    }

    [void]removeAcls([string]$PermissionString) {
        $this.Acls.Remove($PermissionString)
    }
}


class User : SecurityObject {
    [String] $firstName
    [String] $lastName
    [SecureString] $password
    [String] $OU
    [string]$userAccountControl = "0x200"

    User([String] $firstName,[String] $lastName,[SecureString] $password){
        $this.firstName=$firstName
        $this.lastName=$lastName
        $this.password=$password
    }

    User([String] $firstName,[String] $lastName,[SecureString] $password, [Acl[]]$acls): base($acls){
        $this.firstName=$firstName
        $this.lastName=$lastName
        $this.password=$password
    }

    [string] get_sAMAccountName(){
        return [string]::Format("{0}{1}", $this.firstName[0], $this.lastName).ToLower()
    }

    [hashtable] toHashtable(){
        $bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($this.password)
        $clearPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
        [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)

        return @{
            "Name" = "$($this.firstName) $($this.lastName)"
            "OU" = $this.OU
            "Password" = $clearPassword
        }
    }
}

class Group : SecurityObject {
    [String] $name
    [String[]]$members
    [String] $OU

    Group() {}

    Group([String] $name, [String[]]$members){

        $this.members = $members
        $this.name = $name
    }

    Group([String] $name, [String[]]$members, [Acl[]]$acls) : base($acls){

        $this.members = $members
        $this.name = $name
    }
}

enum AclType{
    Allow
    Deny
}
class Acl{
    [String] $trustee
    [String] $right
    [AclType]$type
    # Attribute, class or extended right the right is limited to (member,
    # User-Force-Change-Password...). Empty: the right applies to the whole object
    [String]$objectType

    Acl([String]$trustee, [String]$right, [AclType]$type, [String]$objectType){
        $this.trustee=$trustee
        $this.right=$right
        $this.type=$type
        $this.objectType=$objectType
    }
}


$files = @(
    "$PSScriptRoot/Creation.ps1"
    "$PSScriptRoot/Deletion.ps1"
    "$PSScriptRoot/Security.ps1"
    "$PSScriptRoot/FileIO.ps1"
    "$PSScriptRoot/Util.ps1"
)

foreach ($file in $files) {
    . $file
}

Export-ModuleMember -Function @(
    "AddADUser", "AddADGroup", "AddOU",
    "removeUsers", "removeGroups", "removeOUs", "undo",
    "Set-WeakPasswordPolicy",
    "getUsersFromFile", "getGroupsFromFile", "getOUsFromFile", "ConvertTo-SamAccountName","splitFullName","addAcl","removeAcl","getObjectDn","expandOUPaths"
)