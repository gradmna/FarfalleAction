skt = require("socket")
yy = require("yyjson-nd")

canProvide = {"__send2Castle"}

function tern(b,y,n)
	if b then return y end
	return n
end

function aInB(A,b)
	local mt = getmetatable(b).name
	local pairer = tern((mt=="yyjson_mut_mt") or (mt=="yyjson_mt"), yyIPairs, ipairs)
	for _,a in pairer(b) do if a == A then return true end end
	return false
end

function split(s,D) -- split string by delimeter
	local o = {}
	local d = D:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%1")
	d = string.format("([^%s]*)%s?",d,d)
	if D == "" then d = "(.)" end
	for a in s:gmatch(d) do table.insert(o,a) end
	return o
end

function printf(a,...)
	local raw = skt.gettime()
	local pref = string.format("[clangAST.lua] %s.%03d",os.date("%Y/%m/%d %X",math.floor(raw)),math.floor((raw*1000))%1000)
	local function internal(s)
		print(pref,"--",s)
	end
	local o = string.format(tostring(a),...)
	local oLn = split(o,"\n")
	for _,l in ipairs(oLn) do internal(l) end
end

function printfWrap(a,...)
	local o = string.format(tostring(a),...)
	local s = {}
	local d = ""
	for _,c in ipairs(split(o,d)) do
		(function()
			local more = (#c)+(#d)
			if #s == 0 or ((#(s[#s]))+more) > 76 then
				table.insert(s,c)
				return
			end
			s[#s] = s[#s]..d..c
		end)()
	end
	printf("%s",table.concat(s,"\n"))
end

function err(a,...) error(string.format(tostring(a),...),1) end

--[[function keyinator(T)
	function internal(t,d)
		local branches = {m="|-- ",l="`-- ",afterM="|   ",afterL="    "}
		local function report(K,k)
			local fn = ({string = function(v)return dkjson.encode(v)end, number = tostring, boolean = tostring})[type(t[K])]
			printf("%s",table.concat({d,branches[k],K,string.format(" (%s)",tern(type(fn)=="function",fn,type)(t[K]).."")},""))
		end
		if type(t) ~= "table" then return end
		local nonTbls = {}
		local tbls = {}
		for k, v in ipairs({"FPEvalMethod","access","anyInit","argType","array_filler","baseInit","bases","begin","boundToLValueRef","canConstDefaultInit","canOverflow","canPassInRegisters","castKind","cc","cleanupsHaveSideEffects","col","completeDefinition","computeLHSType","computeResultType","const","constexpr","constructionKind","containsUnexpandedPack","conversionFunc","copyAssign","copyCtor","ctorType","decl","defaultArg","defaultCtor","defaultedIsConstexpr","definitionData","depth","desugaredQualType","dtor","end","exceptionSpec","exists","expansionLoc","explicitlyDefaulted","explicitlyDeleted","field","file","fixedUnderlyingType","foundReferencedDecl","fpoptions","hadMultipleCandidates","hasBraces","hasConstParam","hasConstexprNonCopyMoveConstructor","hasElse","hasUserDeclaredConstructor","hasVar","hasVariantMembers","id","implicit","implicitHasConstParam","includedFrom","index","inherited","inherited from","init","initStyle","inline","inner","irrelevant","isAbstract","isAggregate","isAlias","isArray","isArrow","isBitfield","isConstexpr","isData","isDependent","isEmpty","isExpr","isFunction","isGlobal","isImplicit","isInline","isInstantiationDependent","isLiteral","isMacroArgExpansion","isNested","isPOD","isPack","isParameterPack","isPartOfExplicitCast","isPlacement","isPolymorphic","isPostfix","isReferenced","isStandardLayout","isTrivial","isTriviallyCopyable","isUsed","kind","language","line","list","loc","lookups","mangledName","member","message","moveAssign","moveCtor","name","needsImplicit","needsOverloadResolution","nominatedNamespace","nonOdrUseReason","nonTrivial","nrvo","offset","opcode","operatorDeleteDecl","operatorNewDecl","originalNamespace","ownedTagDecl","pack_index","parentDeclContextId","path","presumedLine","previousDecl","pure","qualType","qualifier","qualifiers","range","refQualifier","referencedDecl","referencedMemberDecl","scopedEnumTag","simple","size","spellingLoc","storageClass","storageDuration","tagUsed","target","temp","templateName","tokLen","transformKind","trivial","type","typeAliasDeclId","userDeclared","userProvided","usesADL","value","valueCategory","variadic","virtual","visibility","volatile","writtenAccess","zeroing"}) do
			(function()
				if type(v)=="table" then return table.insert(tbls,k) end
				table.insert(nonTbls,k)
			end)()
		end
		local all = nonTbls
		for _,k in ipairs(tbls) do table.insert(all,k) end
		for idx,K in ipairs(all) do
			local k = tern(idx==#all,"l","m")
			report(K,k)
			if type(t[K])=="table" then internal(t[K],d..branches["after"..k:upper()]) end
		end
	end
	printf("<keyinator input>")
	internal(T,"")
end]]

function bench(fn,...)
	local str = ...
	if str == nil then str = "finished" end
	local a = skt.gettime()
	local res = {fn(table.unpack({...},2))}
	printf("%s in %.02fs",str,skt.gettime()-a)
	return table.unpack(res)
end

function yyIPairs(yyArr)
	local idx = 0
	return function()
		local ret = {idx,yyArr[idx]}
		idx = idx + 1
		if ret[2]~=nil then return table.unpack(ret) end
	end
end

function yyLen(yyArr)
	local o = 0
	for O in yyIPairs(yyArr) do o = O+1 end
	return o
end

function yyUnpack(yyArr,...)
	local a = {...}
	local cnt = tern(#a>0,a[1],0)
	local lim = tern(#a>1,function() return a[2]+1 end,yyLen)(yyArr)
	local o = {}
	while cnt<lim do
		local v = yyArr[cnt]
		if v == nil then return o end
		table.insert(o,v)
		cnt = cnt + 1
	end
	return table.unpack(o)
end

function findInAst(kind,F,...)
	local xtra = {}
	local function separateK(k)
		local O = split(k,".")
		local o = {}
		local idx = 1
		while idx <= #O do
			local s = O[idx]
			while s[#s] == "\\" do
				if O[idx+1]==nil then break end
				idx = idx + 1
				s = s..O[idx]
			end
			table.insert(o,s)
			idx = idx + 1
		end
		return o
	end
	local function add2xtra(K,V)
		local function escK(...)
			local esc = {}
			for _,k in ipairs({...}) do table.insert(esc,({k:gsub("\\.","\\.")})[1]) end
			return table.concat(esc,".")
		end
		local function internal(K,V,first)
			if first then K = escK(K) end
			if type(V) == "table" then
				for k, v in pairs(V) do internal(K.."."..escK(k),v,false) end
				return
			end
			if type(xtra[K]) ~= "table" then xtra[K] = {} end
			table.insert(xtra[K],V)
		end
		internal(K,V,true)
	end
	local args = {...}
	if type(F) == "table" then table.insert(args,1,F) end
	for _,a in ipairs(args) do for k, v in pairs(a) do add2xtra(k,v) end end
	local fn = (function(realFn)
		return function(inn)
			for K, values in pairs(xtra) do
				local base = inn
				for _,k in ipairs(separateK(K)) do base = base[k] end
				for _,v in ipairs(values) do
					if base==v then return realFn(inn) end
				end
			end
			return false
		end
	end)(tern(type(F)=="function",F,function()return(true)end))
	for aIdx,a in ipairs(ast) do
		for _,inn in yyIPairs(a.inner) do
			if (inn.kind == kind) and fn(inn) then return inn end
		end
	end
	return nil
end

function parseMain()
	local o = {}
	local function statements(astInp,...)
		local o = {}
		for aIdx,a in ipairs({...}) do
			if a.kind ~= "ParmVarDecl" then err("invalid arg #%d type",aIdx) end
			table.insert(o,{"expect",a.name,a.type.qualType})
		end
		local function expression(e)
			if e.kind == "CallExpr" then
				local what = e.inner[0]
				while what.kind ~= "DeclRefExpr" do what = what.inner[0] end
				what = what.referencedDecl.name
				printf("call leads to: \"%s\"",what)
				ret = {"call",what}
				for _,innE in ipairs({yyUnpack(e.inner,1)}) do table.insert(ret, expression(innE)) end
				-- todo: `doFn(what)`, the final puzzle piece of this whole program
				return ret
			end
			if e.kind == "BinaryOperator" or e.kind == "UnaryOperator" then
				local ret = {"cmnOp",e.opcode}
				for _,innE in ipairs({yyUnpack(e.inner)}) do table.insert(ret, expression(innE)) end
				return ret
			end
			if e.kind == "IntegerLiteral" then
				return {"num"}
			end
			printf("\x1b[1m!!\x1b[0m unknown expression \"%s\"!", e.kind)
			return {}
		end
		local function internal(astInp)
			printf("internal got recursed into!")
			if astInp==nil then return {} end
			local ret = {}
			for idx, s in yyIPairs(astInp) do
				(function()
					printf("statement #%d: %s", idx+1, s.kind)
					if s.kind == "IfStmt" or s.kind == "WhileStmt" then
						local when, body, elseBd = yyUnpack(s.inner)
						printf(body)
						when = expression(when)
						body = internal(body)
						elseBd = tern(s.hasElse,internal,function() return {} end)(elseBd)
						printf(when)
						printf(body)
						table.insert(ret,{"i"..tern(s.hasElse,"e","f"),when})
						return
					end
					printf("statement didn't get handled, maybe an expression instead?")
					table.insert(ret,expression(s))
				end)()
			end
			return ret
		end
		local ret = internal(astInp)
		for _, a in ipairs(ret) do table.insert(o,a) end
		return o
	end
	local function doFn(_)
		local fn = findInAst("FunctionDecl", {name = _})
		o[fn.name] = (function()
			local name = fn.name
			local inner = fn.inner
			local args = yyLen(inner)-1
			local last = inner[args]
			if last==nil or (last.kind~="CompoundStmt" and (not (aInB(name,canProvide)))) then err("cant provide func \"%s\"",name) end
			printf("%d args, %d statements in body (%s)", args, yyLen(last.inner), name)
			return statements(last.inner,yyUnpack(inner,0,args-1))
		end)()
	end
	doFn("main")
	return o
end

printf("parsing asts…")
size = bench(function()
	local sIO = io.open("sizes.json","rb")
	local s = yy.load_mut(sIO:read("*a"))
	sIO:close()
	return s
end, "yyjson-nd parsed sizes")
ast = bench(function()
	local res = {}
	for idx,f in ipairs({table.unpack(arg)}) do
		local fIO = io.open(f,"rb")
		table.insert(res,yy.load_mut(fIO:read("*a")))
		fIO:close()
	end
	return res
end,"yyjson-nd parsed jsons")
print(require("dkjson").encode(bench(parseMain,"entrypoint and callee functions got parsed")))
-- print(findInAst("FunctionDecl", {["type"] = {qualType = "TTF_Font *(const char *, int)"}}))